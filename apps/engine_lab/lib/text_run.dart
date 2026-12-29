// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:engine/engine.dart';
import 'package:engine/src/text/text_messages.g.dart';
import 'package:engine/src/text/text_reader.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the images in the app's own folder without anyone touching the phone.
/// `tool/text_on_emulator.sh` puts them there and follows the system log.
class TextRunPage extends StatefulWidget {
  const TextRunPage({required this.time, super.key});

  /// How long to go on. Every image is read once when this is zero.
  final Duration time;

  static const String folder =
      '/data/user/0/app.shuddhify.engine_lab/files/text-run';

  /// Null unless the script has left the number of minutes on the phone.
  static Duration? timeFromScript() {
    final file = File('$folder/minutes.txt');
    if (!file.existsSync()) return null;
    return Duration(minutes: int.parse(file.readAsStringSync().trim()));
  }

  @override
  State<TextRunPage> createState() => _TextRunPageState();
}

class _TextRunPageState extends State<TextRunPage> {
  final RealEngine _engine = RealEngine();
  String _status = 'Starting';

  @override
  void initState() {
    super.initState();
    _run().catchError((Object error) => _say('failed: $error'));
  }

  void _say(String text) {
    // The script reads this from the system log.
    // ignore: avoid_print
    print('TEXT_RUN $text');
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    final files =
        Directory('${TextRunPage.folder}/gallery')
            .listSync(recursive: true)
            .whereType<File>()
            .map((file) => file.path)
            .toList()
          ..sort();
    _say('started, ${files.length} images');
    final clock = Stopwatch()..start();
    bool isOver() => widget.time > Duration.zero && clock.elapsed > widget.time;
    if (widget.time == Duration.zero) await _readOtherScripts();
    do {
      await _readAll(files, isOver);
    } while (widget.time > Duration.zero && !isOver());
    _say('finished');
  }

  /// Whether the reader notices writing that it does not know.
  Future<void> _readOtherScripts() async {
    final folder = Directory('${TextRunPage.folder}/other');
    if (!folder.existsSync()) return;
    final trial = File('${TextRunPage.folder}/trial.json');
    if (trial.existsSync()) {
      return _readForTrial(
        folder,
        jsonDecode(trial.readAsStringSync()) as Map<String, Object?>,
      );
    }
    final read = <String>[];
    for (final file in folder.listSync().whereType<File>()) {
      final address = '${Uri.file(file.path)}';
      read.add(
        jsonEncode(<String, Object?>{
          'name': file.uri.pathSegments.last,
          'text': await _engine.readText(address),
          'unread': await _engine.seesUnreadWriting(address),
        }),
      );
    }
    File('${TextRunPage.folder}/other.jsonl')
        .writeAsStringSync(read.join('\n'));
    _say('read ${read.length} in other scripts');
  }

  /// C43: each image once, as [trial] says, timed. `maxPixels` is how large the
  /// reader sees it, and `latin` asks the reader for Latin letters instead of
  /// the engine's, which only the lab app has.
  Future<void> _readForTrial(
    Directory folder,
    Map<String, Object?> trial,
  ) async {
    final maxPixels = (trial['maxPixels'] as num?)?.toInt() ?? 800000;
    final latin = trial['latin'] == true;
    final api = TextApi();
    const lab = MethodChannel('lab/latin');
    final files = folder.listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    final read = <String>[];
    final clock = Stopwatch();
    for (final file in files) {
      clock
        ..reset()
        ..start();
      final List<TextLine>? lines;
      if (latin) {
        final found = await lab.invokeListMethod<List<Object?>>('read', {
          'path': file.path,
          'maxPixels': maxPixels,
        });
        lines = <TextLine>[
          for (final line in found ?? const <List<Object?>>[])
            TextLine(
              text: line[0]! as String,
              left: 0,
              top: 0,
              right: 1,
              bottom: 1,
              confidence: (line[1]! as num).toDouble(),
            ),
        ];
      } else {
        lines = await api.readText(
          '${Uri.file(file.path)}',
          maxPixels,
          0,
          0,
          1,
        );
      }
      final ms = clock.elapsedMilliseconds;
      final text = lines == null
          ? null
          : ImageText(<TextLine>[
              for (final line in lines)
                line..text = withoutBengaliDigits(line.text),
            ]);
      read.add(
        jsonEncode(<String, Object?>{
          'name': file.uri.pathSegments.last,
          'text': text?.text,
          'unread': text?.seesUnread ?? false,
          'ms': ms,
        }),
      );
      if (read.length % 250 == 0) _say('trial read ${read.length}');
    }
    File('${TextRunPage.folder}/other.jsonl')
        .writeAsStringSync(read.join('\n'));
    _say('read ${read.length} in other scripts');
  }

  Future<void> _readAll(List<String> files, bool Function() isOver) async {
    final clock = Stopwatch()..start();
    final read = <String>[];
    var next = 0;
    var missing = 0;
    Future<void> lane() async {
      while (next < files.length && !isOver()) {
        final path = files[next++];
        final text = await _engine.readText('${Uri.file(path)}');
        if (text == null) missing++;
        read.add(jsonEncode(<String, String?>{'path': path, 'text': text}));
      }
    }

    // As many as the scan has open.
    await Future.wait(<Future<void>>[lane(), lane()]);
    if (widget.time == Duration.zero) {
      File('${TextRunPage.folder}/read.jsonl')
          .writeAsStringSync(read.join('\n'));
    }
    final each = clock.elapsedMilliseconds / read.length;
    _say(
      'read ${read.length}, not opened $missing, '
      '${each.toStringAsFixed(0)} ms each',
    );
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}
