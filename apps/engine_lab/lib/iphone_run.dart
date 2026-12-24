import 'dart:convert';
import 'dart:io';

import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/messages.g.dart';
import 'package:material_ui/material_ui.dart';

/// Runs the engine on the simulator's photos without anyone touching it.
/// `tool/iphone_on_simulator.sh` starts it and collects what it writes.
class IphoneRunPage extends StatefulWidget {
  const IphoneRunPage({super.key});

  /// Set by the script when it starts the app.
  static bool get isWanted =>
      Platform.isIOS && Platform.environment['LAB_RUN'] == '1';

  @override
  State<IphoneRunPage> createState() => _IphoneRunPageState();
}

class _IphoneRunPageState extends State<IphoneRunPage> {
  String _status = 'Starting';

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    // ignore: avoid_print
    print('LAB_RUN $text');
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    final phone = PhoneApi();
    final photos = IphoneApi();
    final folder = await phone.privateFolder();
    final facts = await phone.permissionFacts();
    _say('permission all=${facts.all} asked=${facts.asked}');
    final clock = Stopwatch()..start();
    final ids = await photos.imageIds(null);
    _say('listed ${ids.length} ids in ${clock.elapsedMilliseconds} ms');
    clock.reset();
    final rows = await photos.images(ids);
    _say('described ${rows.length} in ${clock.elapsedMilliseconds} ms');
    final byId = {for (final row in rows) row.id: row};
    final out = File('$folder/readings.jsonl').openWrite();
    var next = 0;
    var failed = 0;
    clock.reset();
    Future<void> lane() async {
      while (next < ids.length) {
        final id = ids[next++];
        final row = byId[id]!;
        final own = Stopwatch()..start();
        PhotoReading? r;
        String? error;
        try {
          r = await photos.read(id, 1600, 256);
        } catch (e) {
          error = '$e';
          if (failed++ < 5) _say('could not read ${row.name}: $e');
        }
        List<Object?> box(FoundBox b) => [b.left, b.top, b.right, b.bottom];
        out.writeln(
          jsonEncode(<String, Object?>{
            'name': row.name,
            'listed_bytes': row.bytes,
            'taken': row.takenAtSeconds,
            'ms': own.elapsedMilliseconds,
            'error': error,
            if (r != null) ...{
              'bytes': r.file?.bytes,
              'sha256': r.file?.contentKey
                  .map((b) => b.toRadixString(16).padLeft(2, '0'))
                  .join(),
              'make': r.file?.cameraMake,
              'exposure': r.file?.hasExposure,
              'faces': r.faces.map(box).toList(),
              'lines': [
                for (final l in r.lines) [l.text, l.confidence, ...box(l.box)],
              ],
              'areas': r.textAreas.map(box).toList(),
              'labels': {for (final l in r.labels) l.name: l.confidence},
              'preview': [r.previewWidth, r.previewHeight],
              'rgba': base64Encode(gzip.encode(r.previewRgba)),
            },
          }),
        );
        if (next % 100 == 0) _say('read $next');
      }
    }

    await Future.wait([lane(), lane()]);
    await out.close();
    final each = clock.elapsedMilliseconds / ids.length;
    _say('read all, $failed failed, ${each.toStringAsFixed(0)} ms each');
    _say('finished');
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}
