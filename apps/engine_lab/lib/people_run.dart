// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/messages.g.dart';
import 'package:material_ui/material_ui.dart';

import 'iphone_run.dart';
import 'own_photo_cost.dart';

/// Scans real photos of people with greetings on them, and says about each one
/// where it went and what both looks for people see.
/// `tool/people_photos.py` makes the photos and judges the answers.
class PeopleRunPage extends StatefulWidget {
  const PeopleRunPage({
    this.out,
    this.posters = false,
    this.news = false,
    this.look = false,
    super.key,
  });

  /// A folder on the computer, in the iPhone simulator only.
  final String? out;

  /// The drawn posters of `tool/posters.py` instead of photos of people.
  final bool posters;

  /// The drawn news, tips and messages of `tool/news.py` (C51).
  final bool news;

  static bool get newsIsWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/news-run').existsSync();

  /// The images of `tool/take_a_look.py`, and which of them "Tick all" may take
  /// on Take a look after the careful look for people (B75).
  final bool look;

  static bool get lookIsWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/look-run').existsSync();

  static bool get postersAreWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/posters-run')
          .existsSync();

  /// True when `tool/people_on_emulator.sh` has left its mark on the phone.
  static bool get isWanted =>
      File('/data/user/0/app.shuddhify.engine_lab/files/people-run')
          .existsSync();

  @override
  State<PeopleRunPage> createState() => _PeopleRunPageState();
}

class _PeopleRunPageState extends State<PeopleRunPage> {
  final RealEngine _engine = RealEngine();
  String _status = 'Starting';
  Widget? _cost;

  static final DateTime _ownDay = DateTime(2026, 12, 25);

  @override
  void initState() {
    super.initState();
    _run().catchError((Object e, StackTrace s) => _say('failed $e $s'));
  }

  void _say(String text) {
    // The script reads this from the system log.
    // ignore: avoid_print
    print('PEOPLE_RUN $text');
    if (widget.out != null) {
      final part = widget.posters
          ? 'posters'
          : widget.news
          ? 'news'
          : 'people';
      File('${widget.out}/$part.txt')
          .writeAsStringSync('$text\n', mode: FileMode.append);
    }
    if (mounted) setState(() => _status = text);
  }

  Future<void> _run() async {
    _say('started');
    final names = Platform.isIOS ? await _prepare() : await _listed();
    final clock = Stopwatch()..start();
    final end = await _engine.scan(fresh: true).last;
    _say(
      '${end.stage.name}, ${end.total} images in ${clock.elapsed.inSeconds} s',
    );
    _engine.scanTimes.forEach((label, part) {
      _say('$label: ${part.count} times, ${part.time.inMilliseconds} ms');
    });
    final found = {
      for (final shelf in Shelf.values)
        for (final f in await _engine.findings(shelf, limit: 5000))
          f.item.id: f,
    };
    var offered = const <String>{};
    var passed = const <String>{};
    if (widget.look) (:offered, :passed) = await _lookCarefully();
    final posters = {
      for (final f in await _engine.posters(limit: 5000)) f.item.id,
    };
    final news = {for (final f in await _engine.news(limit: 5000)) f.item.id};
    for (final MapEntry(key: id, value: name) in names.entries) {
      final f = found[id];
      _say(
        jsonEncode({
          'name': name,
          'shelf': f?.shelf.name,
          'confidence': f?.confidence,
          'ticked': f?.tickedInAdvance ?? false,
          'guards': [for (final g in f?.guards ?? <Guard>[]) g.name],
          'poster': posters.contains(id),
          'news': news.contains(id),
          if (widget.look) ...{
            'offered': offered.contains(id),
            'passed': passed.contains(id),
          },
          'looks': widget.posters
              ? await _posterNotes(id)
              : widget.news
              ? await _newsNotes(id)
              : Platform.isIOS
              ? await _iphoneLooks(id)
              : await _looks(id),
        }),
      );
    }
    if (!widget.posters && !widget.news && !widget.look) {
      await _ownPhotos();
      if (Platform.isAndroid) await _ownPhotoCost();
    }
    _say('finished');
  }

  /// Who waited, and who passed.
  Future<({Set<String> offered, Set<String> passed})> _lookCarefully() async {
    Future<Map<String, Finding>> shelf() async => {
      for (final f in await _engine.findings(Shelf.notSure, limit: 5000))
        f.item.id: f,
    };
    final before = await shelf();
    final clock = Stopwatch()..start();
    var first = 0;
    var last = const CarefulLook(passed: {}, waiting: 0);
    await for (final now in _engine.lookCarefully()) {
      if (first == 0) first = now.waiting + now.passed.length;
      last = now;
    }
    _say(
      'careful look: $first images waited, ${last.passed.length} passed, '
      '${last.waiting} left, ${clock.elapsedMilliseconds} ms',
    );
    final after = await shelf();
    return (
      offered: {
        ...last.passed,
        // Now they are where people go, or on another shelf.
        for (final MapEntry(key: id, value: f) in before.entries)
          if (after[id]?.confidence != f.confidence) id,
      },
      passed: last.passed,
    );
  }

  /// What stands against it as news, and on Android what was read.
  Future<String> _newsNotes(String id) async {
    final words = Platform.isAndroid
        ? await _engine.readText('content://media/external/images/media/$id')
        : null;
    return '${await _engine.explainNews(id)}; '
        '${words?.replaceAll('\n', ' | ')}';
  }

  /// What stands against it, and on Android what was read.
  Future<String> _posterNotes(String id) async {
    final words = Platform.isAndroid
        ? await _engine.readText('content://media/external/images/media/$id')
        : null;
    return '${await _engine.explainPoster(id)}; '
        '${words?.replaceAll('\n', ' | ')}';
  }

  /// Asks for one own photo until there is none three times, and says how long each took.
  Future<void> _ownPhotos() async {
    final without = <String>{};
    // The first answer can be late, because the models are loaded for it.
    for (var none = 0; none < 3;) {
      final clock = Stopwatch()..start();
      final found = await _engine.ownPhoto(_ownDay, without: without);
      final took = clock.elapsedMilliseconds;
      _say(
        'own ${jsonEncode({'name': found == null ? null : await _nameOf(found.id), 'taken': '${found?.addedAt}', 'ms': took})}',
      );
      found == null ? none++ : without.add(found.id);
    }
  }

  Future<void> _ownPhotoCost() async {
    final names = await _listed();
    final over = Completer<void>();
    setState(
      () => _cost = OwnPhotoCost(
        engine: _engine,
        day: _ownDay,
        // The same ones again, so that there is enough to scroll.
        shelf: [for (var i = 0; i < 4; i++) ...names.keys],
        withPeople: {
          for (final MapEntry(key: id, value: name) in names.entries)
            if (name.contains('_people')) id,
        },
        say: _say,
        onEnd: ([error, stack]) =>
            error == null ? over.complete() : over.completeError(error, stack),
      ),
    );
    await over.future;
  }

  static Future<String> _nameOf(String id) async => Platform.isIOS
      ? (await IphoneApi().images([id], const {})).single.name ?? ''
      : (await _listed())[id]!;

  static Future<Map<String, String>> _listed() async => {
    for (final row in await PhoneApi().listImages(null, 5000))
      '${row.id}': row.name,
  };

  /// Forwards have no telling name on an iPhone. The album is the sign.
  static Future<Map<String, String>> _prepare() async {
    final photos = IphoneApi();
    final rows = await photos.images(await photos.imageIds(null), const {});
    final names = <String, String>{
      for (final row in rows)
        if (row.name case final name? when name.contains('-WA')) row.id: name,
    };
    final error = await IphoneRunPage.lab.invokeMethod<String>('prepare', {
      'dates': <String, int>{},
      'albums': {'WhatsApp': names.keys.toList()},
    });
    if (error != null) throw StateError(error);
    return names;
  }

  /// How many faces the quick and the careful look see, how long both take, and
  /// how sure the model for whole people is.
  static Future<String> _looks(String id) async {
    final api = SafetyApi();
    final uri = 'content://media/external/images/media/$id';
    final said = <String>[];
    Future<void> look(String what, Future<int> Function() count) async {
      final clock = Stopwatch()..start();
      said.add('$what ${await count()} in ${clock.elapsedMilliseconds} ms');
    }

    await look(
      'quick',
      () async => (await api.inspect(uri, 512, 0.05, 256))!.faces.length,
    );
    late PeopleRow people;
    await look('careful', () async {
      people = (await api.findPeople(uri, 1600, 0.1, 0.5, 0.6))!;
      return people.faces.length;
    });
    return '${said.join(', ')}, somebody ${people.person.toStringAsFixed(2)}, '
        'in a part ${people.personInPart.toStringAsFixed(2)}';
  }

  static Future<String> _iphoneLooks(String id) async {
    // Only the second one, because reading takes long in the simulator. On the
    // whole image alone, and then with the parts, as the engine does.
    final said = <String>[];
    for (final part in <double>[1, 0.5]) {
      final clock = Stopwatch()..start();
      final people = await IphoneApi().findPeople(id, 2400, part);
      said.add(
        '$part: ${people?.faces.length} faces, ${people?.bodies.length} bodies '
        'in ${clock.elapsedMilliseconds} ms',
      );
    }
    return said.join('; ');
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: _cost ?? Center(child: Text(_status)));
}
