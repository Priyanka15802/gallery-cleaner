// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/messages.g.dart';
import 'package:material_ui/material_ui.dart';

/// Looks at the photos of `tool/own_photos.py` for shots of one moment and for
/// blurred ones (B78), and says about each where it went.
/// `tool/own_photos.py` judges the answers.
class OwnPhotosRunPage extends StatefulWidget {
  const OwnPhotosRunPage({super.key});

  /// True when `tool/people_on_emulator.sh` has left its mark on the phone.
  static bool get isWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/own-run').existsSync();

  @override
  State<OwnPhotosRunPage> createState() => _OwnPhotosRunPageState();
}

class _OwnPhotosRunPageState extends State<OwnPhotosRunPage> {
  final RealEngine _engine = RealEngine();
  String _status = 'Starting';

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    // The script reads this from the system log.
    // ignore: avoid_print
    print('PEOPLE_RUN $text');
    if (mounted) setState(() => _status = text);
  }

  Future<int> _search() async {
    final clock = Stopwatch()..start();
    await _engine.scan(fresh: true).last;
    return clock.elapsedMilliseconds;
  }

  Future<void> _run() async {
    _say('started');
    final names = <String, String>{
      for (final row in await PhoneApi().listImages(null, 5000))
        '${row.id}': row.name,
    };
    // The first one also loads the models.
    _say('own photos: the first search took ${await _search()} ms');
    // In turns, because a test phone is not equally fast all the time. While
    // somebody waits for the look, it has to stand back.
    final alone = <int>[], besides = <int>[];
    for (var i = 0; i < 4; i++) {
      alone.add(await _search());
      final search = _search();
      final heard = <int>[];
      final waiting = _engine.lookAtOwnPhotos().listen(
        (now) => heard.add(now.done),
      );
      besides.add(await search);
      if (heard.isNotEmpty && heard.last > heard.first) {
        _say('own photos: ${heard.last} opened during a search');
      }
      await waiting.cancel();
    }
    _say('own photos: searches alone $alone ms');
    _say('own photos: searches while the look waits $besides ms');
    OwnPhotosLook? first;
    var last = const OwnPhotosLook(done: 0, total: 0);
    final clock = Stopwatch()..start();
    await _engine.lookAtOwnPhotos().forEach((now) {
      first ??= now;
      last = now;
    });
    final took = clock.elapsedMilliseconds;
    _say(
      'own photos: ${last.done} of ${last.total} in $took ms, '
      '${took ~/ max(1, last.done - (first?.done ?? 0))} ms each',
    );
    // What was seen outlasts a new search.
    await _search();

    final ticked = <String>{
      for (final shelf in Shelf.values)
        for (final f in await _engine.findings(shelf, limit: 5000))
          if (f.tickedInAdvance) f.item.id,
    };
    final groups = await _engine.alikePhotos(limit: 5000);
    final inGroup = <String, (String, int, OwnShot)>{
      for (final group in groups)
        for (final (at, shot) in group.shots.indexed)
          shot.finding.item.id: (group.key, at, shot),
    };
    final poor = <String, OwnShot>{
      for (final shot in await _engine.blurredPhotos(limit: 5000))
        shot.finding.item.id: shot,
    };
    final alike = await _engine.alikeSummary();
    final blurred = await _engine.blurredSummary();
    _say(
      'own photos: ${alike.groups} groups with ${alike.count} more photos, '
      '${blurred.count} blurred or dark',
    );
    for (final MapEntry(key: id, value: name) in names.entries) {
      final (key, at, shot) = inGroup[id] ?? (null, null, null);
      _say(
        jsonEncode({
          'name': name,
          'group': key,
          'place': at,
          'poor': poor.containsKey(id),
          'others': (shot ?? poor[id])?.goesWithOthers ?? false,
          'ticked':
              ticked.contains(id) ||
              (shot?.finding.tickedInAdvance ?? false) ||
              (poor[id]?.finding.tickedInAdvance ?? false),
        }),
      );
    }
    _say('finished');
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}
