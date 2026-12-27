import 'dart:convert';
import 'dart:io';

import 'package:engine/engine.dart';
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
    if (widget.time == Duration.zero) await _readLines();
    do {
      await _readAll(files, isOver);
    } while (widget.time > Duration.zero && !isOver());
    _say('finished');
  }

  /// What the reader makes of writing that it does not know, and how sure it is.
  Future<void> _readLines() async {
    final folder = Directory('${TextRunPage.folder}/other');
    if (!folder.existsSync()) return;
    final read = <String>[];
    for (final file in [
      ...folder.listSync(),
      ...Directory('${TextRunPage.folder}/gallery').listSync(recursive: true),
    ].whereType<File>()) {
      final lines = await _engine.readLines('${Uri.file(file.path)}');
      read.add(
        jsonEncode(<String, Object>{
          'name': file.path,
          'lines': lines ?? const <Object>[],
        }),
      );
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
