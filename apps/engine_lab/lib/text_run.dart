import 'dart:convert';
import 'dart:io';

// ignore: implementation_imports
import 'package:engine/src/text/text_messages.g.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the images in the app's own folder without anyone touching the phone.
/// `tool/text_on_emulator.sh` starts it and reads its lines from the system log.
class TextRunPage extends StatefulWidget {
  const TextRunPage({required this.bench, required this.time, super.key});

  final bool bench;
  final Duration time;

  static const String folder =
      '/sdcard/Android/data/app.shuddhify.engine_lab/files';

  /// Null unless the script has left its settings on the phone.
  static Map<String, String>? settings() {
    final file = File('$folder/text-run.txt');
    if (!file.existsSync()) return null;
    return Uri.splitQueryString(file.readAsStringSync().trim());
  }

  @override
  State<TextRunPage> createState() => _TextRunPageState();
}

class _TextRunPageState extends State<TextRunPage> {
  final TextApi _api = TextApi();
  String _status = 'Starting';

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    // ignore: avoid_print
    print('TEXT_RUN $text');
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    const root = '${TextRunPage.folder}/gallery';
    final files =
        Directory(root)
            .listSync(recursive: true)
            .whereType<File>()
            .map((f) => f.path)
            .where((p) => p.endsWith('.jpg') || p.endsWith('.png'))
            .toList()
          ..sort();
    _say('images ${files.length}');
    if (widget.bench) {
      final some = <String>[for (var i = 0; i < files.length; i += 4) files[i]];
      for (final script in TextScript.values) {
        for (final pixels in <int>[400000, 800000, 1600000]) {
          for (final lanes in pixels == 800000 ? <int>[1, 2] : <int>[2]) {
            await _pass(root, some, script, pixels, lanes, save: true);
          }
        }
      }
    }
    final clock = Stopwatch()..start();
    var pass = 0;
    while (clock.elapsed < widget.time) {
      await _pass(
        root,
        files,
        TextScript.values[pass++ % 2],
        800000,
        2,
        until: () => clock.elapsed > widget.time,
      );
    }
    _say('finished');
  }

  Future<void> _pass(
    String root,
    List<String> files,
    TextScript script,
    int pixels,
    int lanes, {
    bool save = false,
    bool Function()? until,
  }) async {
    final clock = Stopwatch()..start();
    final out = <String>[];
    var next = 0;
    var missing = 0;
    Future<void> lane() async {
      while (next < files.length && !(until?.call() ?? false)) {
        final path = files[next++];
        final lines = await _api.readText(
          Uri.file(path).toString(),
          pixels,
          script,
        );
        if (lines == null) missing++;
        out.add(
          jsonEncode(<String, Object?>{
            'path': path.substring(root.length + 1),
            'lines': lines?.map((l) => l.text).toList(),
          }),
        );
      }
    }

    await Future.wait(<Future<void>>[for (var i = 0; i < lanes; i++) lane()]);
    final name = '${script.name}-$pixels-$lanes';
    final each = clock.elapsedMilliseconds / (out.isEmpty ? 1 : out.length);
    _say(
      'pass $name read ${out.length}, not opened $missing, '
      '${each.toStringAsFixed(1)} ms each',
    );
    if (save) {
      File('${TextRunPage.folder}/read-$name.jsonl')
          .writeAsStringSync(out.join('\n'));
    }
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}
