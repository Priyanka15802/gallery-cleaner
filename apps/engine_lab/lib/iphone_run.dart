// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/iphone/iphone_video_messages.g.dart';
import 'package:engine/src/reminders/reminder_messages.g.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'hard_run.dart';
import 'people_run.dart';

/// Works through the lab checklist in an iPhone simulator without anyone
/// touching it. `tool/iphone_on_simulator.sh` and the UI test start it with
/// `LAB_RUN` set to the part they want.
class IphoneRunPage extends StatefulWidget {
  const IphoneRunPage({required this.part, required this.out, super.key});

  final String part;

  /// A folder on the computer, which the simulator can write to. Null when the
  /// UI test has started us.
  final String? out;

  static const MethodChannel lab = MethodChannel('lab');

  /// Null when nobody asked for a run. Dart sees no environment on an iPhone,
  /// so Swift passes it on, in the simulator only.
  static Future<Widget?> ifWanted() async {
    if (!Platform.isIOS) return null;
    try {
      final wishes = await lab.invokeMapMethod<String, String>('environment');
      final part = wishes?['LAB_RUN'];
      if (part == null) return null;
      if (part == 'hard') return HardRunPage(out: wishes?['LAB_OUT']);
      if (part == 'people') return PeopleRunPage(out: wishes?['LAB_OUT']);
      return IphoneRunPage(part: part, out: wishes?['LAB_OUT']);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  State<IphoneRunPage> createState() => _IphoneRunPageState();
}

class _IphoneRunPageState extends State<IphoneRunPage> {
  final IphoneApi _photos = IphoneApi();
  final RealEngine _engine = RealEngine();
  final Stopwatch _clock = Stopwatch()..start();
  String _status = 'Starting';

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    if (widget.out != null) {
      File('${widget.out}/${widget.part}.txt')
          .writeAsStringSync('$text\n', mode: FileMode.append);
    }
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    _say('started');
    _say('${await _engine.describePhone()}, ${(await _engine.access()).name}');
    switch (widget.part) {
      case 'allow':
        _check(await _engine.access() == PhotoAccess.notAsked, 'not asked yet');
        _check(await _engine.requestAccess() == PhotoAccess.full, 'allowed');
      case 'prepare':
        await _prepare();
      case 'videos':
        await _videos();
      case 'read':
        await _read();
      case 'scan':
        await _scan();
      case 'bin':
        await _bin();
      case 'closed':
        await _closed();
      case 'notice':
        await _notice();
      case 'times':
        await _times(busy: false);
      case 'busytimes':
        await _times(busy: true);
      case 'fresh':
        await _engine.wipeAppData();
    }
    _say('finished');
  }

  void _check(bool isRight, String what) {
    if (!isRight) throw StateError('Wrong: $what');
    _say('right: $what');
  }

  /// Puts back the dates and the album that the drawn files stand for.
  Future<void> _prepare() async {
    final labels = <String, List<Map<String, Object?>>>{};
    final all = jsonDecode(
      File('${widget.out}/labels.json').readAsStringSync(),
    );
    for (final label in (all as List<Object?>).cast<Map<String, Object?>>()) {
      labels.putIfAbsent(label['sha256']! as String, () => []).add(label);
    }
    final dates = <String, int>{};
    final albums = <String, List<String>>{};
    final pathOf = <String, Object?>{};
    final ids = await _photos.imageIds(null);
    _say('${ids.length} images are listed');
    for (final id in ids) {
      final key = await _photos.contentKey(id);
      final label = labels[_hex(key!)]?.removeLast();
      if (label == null) continue; // The simulator has photos of its own.
      pathOf[id] = label['path'];
      final date = DateTime.parse(label['date']! as String);
      dates[id] = date.millisecondsSinceEpoch ~/ 1000;
      if (label['source'] case 'whatsapp' || 'whatsappBusiness') {
        albums.putIfAbsent('WhatsApp', () => []).add(id);
      }
    }
    final error = await IphoneRunPage.lab.invokeMethod<String>('prepare', {
      'dates': dates,
      'albums': albums,
    });
    if (error != null) throw StateError(error);
    await _save('paths.json', jsonEncode(pathOf));
    _check(pathOf.length > 800, '${pathOf.length} drawn images are there');
  }

  /// `tool/iphone_on_simulator.sh` has added five videos. Two are the same file,
  /// a third has their size, and the smallest is a MOV as the camera writes it.
  Future<void> _videos() async {
    final ids = await IphoneVideoApi().videoIds(null);
    _check(ids.length == 5, '${ids.length} of 5 videos are listed');
    for (final row in await _photos.images(ids)) {
      _say('${row.name}, the list says ${row.bytes} bytes');
    }
    _clock.reset();
    final end = await _engine.scanVideos().last;
    _say('${end.stage.name} in ${_clock.elapsedMilliseconds} ms');
    _check(end.stage == ScanStage.done && end.total == 5, 'the scan ends');
    final all = await _engine.videos();
    for (final f in all) {
      _say(
        '${f.item.source.name} ${f.shelf.name} ${f.item.bytes} bytes, '
        '${f.item.width}x${f.item.height}${f.tickedInAdvance ? ', ticked' : ''}',
      );
    }
    final sizes = [for (final f in all) f.item.bytes];
    _check(
      sizes[0] > 900000 && sizes[4] < 300000 && sizes[1] == sizes[3],
      'the largest comes first',
    );
    _check(all.last.item.source == MediaSource.camera, 'a MOV is their own');
    _check(all.where((f) => f.shelf == Shelf.copies).length == 2, 'one pair');
    _check(all.where((f) => f.tickedInAdvance).length == 1, 'one is ticked');
    _check(
      await _engine.thumbnail(all.first.item.id) != null,
      'a video has a thumbnail',
    );
  }

  /// Writes down everything the phone says about each image.
  Future<void> _read() async {
    final ids = await _photos.imageIds(null);
    _clock.reset();
    final rows = {for (final row in await _photos.images(ids)) row.id: row};
    _say('described ${rows.length} in ${_clock.elapsedMilliseconds} ms');
    final out = <String>[];
    var next = 0;
    var failed = 0;
    _clock.reset();
    Future<void> lane() async {
      while (next < ids.length) {
        final id = ids[next++];
        PhotoReading? reading;
        try {
          reading = await _photos.read(id, 1600, 256);
        } on PlatformException catch (e) {
          if (failed++ < 5) _say('could not read $id: $e');
        }
        if (reading != null) out.add(jsonEncode(_describe(id, reading)));
        if (next % 100 == 0) _say('read $next');
      }
    }

    await Future.wait([lane(), lane()]);
    final each = _clock.elapsedMilliseconds / ids.length;
    _say('read all, $failed failed, ${each.toStringAsFixed(0)} ms each');
    await _save('readings.jsonl', out.join('\n'));
  }

  static Map<String, Object?> _describe(String id, PhotoReading r) {
    List<double> box(FoundBox b) => [b.left, b.top, b.right, b.bottom];
    return {
      'id': id,
      'bytes': r.file?.bytes,
      'make': r.file?.cameraMake,
      'exposure': r.file?.hasExposure,
      'faces': r.faces.map(box).toList(),
      'lines': [
        for (final line in r.lines)
          [line.text, line.confidence, ...box(line.box)],
      ],
      'hindi': [
        for (final line in r.hindiLines ?? <ReadLine>[])
          [line.text, line.confidence, ...box(line.box)],
      ],
      'areas': r.textAreas.map(box).toList(),
      'labels': {for (final l in r.labels) l.name: l.confidence},
      'preview': [r.previewWidth, r.previewHeight],
      'rgba': base64Encode(gzip.encode(r.previewRgba)),
    };
  }

  Future<void> _scan() async {
    await _engine.wipeAppData();
    _clock.reset();
    var last = Duration.zero;
    late ScanProgress end;
    await for (final now in _engine.scan()) {
      end = now;
      if (_clock.elapsed - last < const Duration(seconds: 10)) continue;
      last = _clock.elapsed;
      _say('${now.stage.name} ${now.done} of ${now.total}');
    }
    _say(
      'scanned ${end.total} in ${_clock.elapsed.inSeconds} s, '
      'found ${end.foundCount}',
    );
    _check(end.stage == ScanStage.done, 'the scan ends');
    final findings = [
      for (final shelf in Shelf.values)
        for (final f in await _engine.findings(shelf, limit: 5000))
          {
            'id': f.item.id,
            'source': f.item.source.name,
            'bytes': f.item.bytes,
            'shelf': f.shelf.name,
            'confidence': f.confidence,
            'ticked': f.tickedInAdvance,
            'guards': [for (final g in f.guards) g.name],
            'festival': f.festivalKey,
            'group': f.copyGroup,
          },
    ];
    await _save('findings.json', jsonEncode(findings));

    _clock.reset();
    await _engine.scan().drain<void>();
    _say('a second scan takes ${_clock.elapsedMilliseconds} ms');

    final ids = [for (final f in findings.take(20)) f['id']! as String];
    _clock.reset();
    for (final id in ids) {
      _check(await _engine.thumbnail(id) != null, 'a thumbnail');
    }
    _say('20 thumbnails take ${_clock.elapsedMilliseconds} ms');
  }

  /// `LabTests.swift` answers the phone's questions: first no, then yes. The
  /// oldest images are the simulator's own, so the drawn ones all stay.
  Future<void> _bin() async {
    final all = await _photos.imageIds(null);
    final copy = (await _engine.videos()).singleWhere((f) => f.tickedInAdvance);
    // One question for five images and a video.
    final ids = [...all.sublist(all.length - 5), copy.item.id];
    final before = await _engine.binState();
    _check(!before.canRestoreInApp && !before.canEmptyInApp, 'a closed bin');

    final refused = await _engine.moveToBin(ids);
    _check(refused.cancelledByPerson, 'a no is a no');
    _check((await _photos.images(ids)).length == 6, 'nothing has moved');
    _say('The person said no');
    // Long enough for the test to see it.
    await Future<void>.delayed(const Duration(seconds: 5));

    final moved = await _engine.moveToBin(ids);
    _check(moved.changedIds.length == 6, '5 images and a video have moved');
    _check((await _photos.images(ids)).isEmpty, 'they left the library');
    final after = await _engine.binState();
    _check(after.count == before.count + 6, 'they are counted');
    _check((await _engine.videos()).length == 4, 'the video is off the list');
  }

  /// A search goes on without this screen until the app wants its database. The
  /// script counts what it has read.
  Future<void> _closed() async {
    final isRunning = await IphoneRunPage.lab.invokeMethod<bool>(
      'finishSearch',
    );
    _check(isRunning ?? false, 'the search goes on without the screen');
    await Future<void>.delayed(const Duration(seconds: 60));
    _clock.reset();
    final shelves = await _engine.shelves();
    _say('it gave way in ${_clock.elapsedMilliseconds} ms');
    _check(shelves.isNotEmpty, 'the app sees what was found');
    final again = await IphoneRunPage.lab.invokeMethod<bool>('finishSearch');
    _check(!(again ?? true), 'none starts while the app is open');
  }

  /// Waits until the person has left the app and is back. An app that the phone
  /// stops at once never sees that it was left, only that time has passed.
  Future<({bool sawIt, Duration slept})> _untilBack({
    Future<void> Function()? whenAway,
  }) async {
    final phone = ReminderPhoneApi();
    var sawIt = false;
    var slept = Duration.zero;
    while (true) {
      final before = DateTime.now();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final isAway = !await phone.isAppOnScreen();
      final gap = DateTime.now().difference(before);
      if (gap > slept) slept = gap;
      if (isAway && !sawIt) {
        sawIt = true;
        await whenAway?.call();
      }
      if (!isAway && (sawIt || slept > const Duration(seconds: 3))) {
        return (sawIt: sawIt, slept: slept);
      }
    }
  }

  /// `LabTests.swift` allows notices, and leaves the app twice when it is told to.
  Future<void> _notice() async {
    final reminders = RealReminders();
    Future<ReminderStatus> tell() async {
      await reminders.searchBegins(fresh: true);
      return reminders.tellWhenDone(
        channelName: 'Not on an iPhone',
        title: 'Your search is done',
        body: 'Picked: {count}',
        bodyWithNone: 'None picked',
      );
    }

    Future<List<String>> shown() async =>
        await IphoneRunPage.lab.invokeListMethod<String>('notices') ??
        const <String>[];

    _check(await tell() == ReminderStatus.on, 'notices are allowed');
    await reminders.searchDone(() async => 2);
    _check((await shown()).isEmpty, 'none while the app is open');
    _check(await reminders.searchNotice() == ReminderStatus.off, 'off');

    // Only to know: this phone may stop an app at once that has nothing to do.
    _say('Leave the app now');
    final idle = await _untilBack();
    final slept = (idle.slept.inMilliseconds / 1000).toStringAsFixed(1);

    // As the engine does it. The phone then leaves a search some seconds.
    final search = LaterSearchApi();
    await search.searchIs(SearchState.running);
    await tell();
    _say(
      'Leave the app again. Without a search it stood still for $slept s and '
      '${idle.sawIt ? 'saw' : 'did not see'} that it was left',
    );
    final busy = await _untilBack(
      whenAway: () async {
        await reminders.searchDone(() async => 3);
        await search.searchIs(SearchState.over);
      },
    );
    _check(busy.sawIt, 'a search sees that the app was left');
    final words = await shown();
    _check(
      words.length == 1 && words.single == 'Your search is done: Picked: 3',
      'one notice behind another app: $words',
    );
    await reminders.searchNotice();
    // The phone takes it away in its own time.
    await Future<void>.delayed(const Duration(seconds: 2));
    _check((await shown()).isEmpty, 'it is gone when the app is open again');
  }

  // Only on this branch, to measure.
  Future<void> _times({required bool busy}) async {
    final line = StringBuffer();
    final phone = _TimedPhone((what) => line.write('$what, '));
    final reminders = RealReminders(notices: phone);
    Future<void> tell() async {
      await reminders.searchBegins(fresh: true);
      await reminders.tellWhenDone(
        channelName: 'Not on an iPhone',
        title: 'Your search is done',
        body: 'Picked: {count}',
        bodyWithNone: 'None picked',
      );
    }

    await tell();
    await reminders.searchDone(() async => 2);
    await reminders.searchNotice();
    final search = LaterSearchApi();
    if (busy) await search.searchIs(SearchState.running);
    await tell();
    line.clear();
    phone.clock.reset();
    _say('Leave the app now');
    final quiet = ReminderPhoneApi();
    while (await quiet.isAppOnScreen()) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    line.write('away ${phone.clock.elapsedMilliseconds}, ');
    await reminders.searchDone(() async => 3);
    if (busy) await search.searchIs(SearchState.over);
    line.write('told ${phone.clock.elapsedMilliseconds}, ');
    while (!await quiet.isAppOnScreen()) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    line.write('back ${phone.clock.elapsedMilliseconds}, list');
    for (var i = 0; i < 10; i++) {
      final shown =
          await IphoneRunPage.lab.invokeListMethod<String>('notices') ?? [];
      line.write(' ${shown.length}');
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    _say('times: $line');
    // Before the next words take their place.
    await Future<void>.delayed(const Duration(minutes: 2));
  }

  Future<void> _save(String name, String text) async =>
      File('${widget.out}/$name').writeAsString(text);

  static String _hex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(_status)));
}

class _TimedPhone extends ReminderPhoneApi {
  _TimedPhone(this.note);

  final void Function(String) note;
  final clock = Stopwatch()..start();

  Future<T> _timed<T>(String name, Future<T> Function() ask) async {
    final start = clock.elapsedMilliseconds;
    try {
      final answer = await ask();
      note('$name $start-${clock.elapsedMilliseconds} $answer');
      return answer;
    } catch (e) {
      note('$name $start-${clock.elapsedMilliseconds} $e');
      rethrow;
    }
  }

  @override
  Future<bool> isAppOnScreen() => _timed('onScreen', super.isAppOnScreen);

  @override
  Future<bool> noticesAllowed(NoticeKind kind) =>
      _timed('allowed', () => super.noticesAllowed(kind));

  @override
  Future<void> showNotice(
    NoticeKind kind,
    String channelName,
    String title,
    String body,
  ) => _timed('show', () async {
    await super.showNotice(kind, channelName, title, body);
  });
}
