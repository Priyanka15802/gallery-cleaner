// The lab looks behind the engine's public face on purpose.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/memories/own_photo_finder.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for one own photo while a shelf is scrolled and while a search is
/// running, and says how often it came in time and what it cost the others.
class OwnPhotoCost extends StatefulWidget {
  const OwnPhotoCost({
    required this.engine,
    required this.day,
    required this.shelf,
    required this.withPeople,
    required this.say,
    required this.onEnd,
    super.key,
  });

  final RealEngine engine;
  final DateTime day;

  /// The images to scroll through.
  final List<String> shelf;

  /// Own photos that show people. Every second time they are left out, because
  /// all the others are opened then before there is an answer.
  final Set<String> withPeople;
  final void Function(String text) say;
  final void Function([Object? error, StackTrace? stack]) onEnd;

  @override
  State<OwnPhotoCost> createState() => _OwnPhotoCostState();
}

class _OwnPhotoCostState extends State<OwnPhotoCost> {
  static const int _tries = 10;
  static const Duration _scrolling = Duration(seconds: 4);

  final ScrollController _scroll = ScrollController();
  final Map<String, List<int>> _pictures = {};
  final Map<String, List<int>> _frames = {};
  String _now = '';

  @override
  void initState() {
    super.initState();
    _run().then((_) => widget.onEnd(), onError: widget.onEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static const Map<String, (int, bool)?> _kinds = {
    'alone': null,
    'two at once': (2, false),
    'one': (1, false),
    'one with rests': (1, true),
  };

  Future<void> _run() async {
    await WidgetsBinding.instance.endOfFrame;
    // Not counted: the first pictures, and the models.
    await _scrollThrough('warm', asks: false, at: 0);
    final asked = <String, List<(int, bool)>>{};
    for (var at = 0; at < _tries; at++) {
      for (final MapEntry(key: name, value: kind) in _kinds.entries) {
        _use(kind);
        final answer = await _scrollThrough(name, asks: kind != null, at: at);
        if (answer != null) (asked[name] ??= []).add(answer);
      }
    }
    for (final name in _kinds.keys) {
      final frames = _frames[name]!..sort();
      final pictures = _pictures[name]!..sort();
      widget.say(
        'scrolling, $name: ${frames.length} frames, '
        '${frames.where((ms) => ms > 33).length} over 33 ms, '
        '90 in 100 within ${_part(frames, 0.9)} ms; '
        '${pictures.length} pictures, half within ${_part(pictures, 0.5)} ms, '
        '90 in 100 within ${_part(pictures, 0.9)} ms',
      );
      if (asked[name] case final all?) _sayTries('scrolling, $name', all);
    }
    for (final name in ['alone', 'two at once', 'one with rests', 'alone']) {
      _use(_kinds[name]);
      await _search(name, asks: name != 'alone');
    }
  }

  void _use((int, bool)? kind) {
    if (kind case (final lanes, final rests)) {
      OwnPhotoFinder.lanes = lanes;
      OwnPhotoFinder.rests = rests;
    }
  }

  void _sayTries(String where, List<(int, bool)> all) {
    final found = all.where((one) => one.$2).length;
    widget.say(
      'tries, $where: $found of ${all.length} found, '
      'ms: ${[for (final one in all) one.$1].join(' ')}',
    );
  }

  static int _part(List<int> sorted, double part) =>
      sorted.isEmpty ? 0 : sorted[((sorted.length - 1) * part).round()];

  Future<(int, bool)> _ask(int at) async {
    final clock = Stopwatch()..start();
    final found = await widget.engine.ownPhoto(
      widget.day,
      without: at.isEven ? const {} : widget.withPeople,
    );
    return (clock.elapsedMilliseconds, found != null);
  }

  Future<(int, bool)?> _scrollThrough(
    String name, {
    required bool asks,
    required int at,
  }) async {
    _scroll.jumpTo(0);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    setState(() => _now = name);
    void note(List<FrameTiming> timings) => (_frames[name] ??= []).addAll([
      for (final frame in timings) frame.totalSpan.inMilliseconds,
    ]);
    SchedulerBinding.instance.addTimingsCallback(note);
    final answer = asks ? _ask(at) : null;
    await _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: _scrolling,
      curve: Curves.linear,
    );
    // Frames are told in groups, up to a second late.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    SchedulerBinding.instance.removeTimingsCallback(note);
    return answer;
  }

  /// All images once more, and as many questions as fit in one after the other.
  Future<void> _search(String name, {required bool asks}) async {
    final clock = Stopwatch()..start();
    final tries = <(int, bool)>[];
    Future<void>? asking;
    var isOver = false;
    Future<void> ask() async {
      while (!isOver && tries.length < _tries) {
        tries.add(await _ask(tries.length));
      }
    }

    await for (final now in widget.engine.scan(fresh: true)) {
      if (asks && now.stage == ScanStage.reading) asking ??= ask();
      if (now.isFinished) {
        isOver = true;
        widget.say(
          'searching, $name: ${now.stage.name}, ${now.total} images '
          'in ${clock.elapsedMilliseconds} ms',
        );
      }
    }
    await asking;
    if (asks) _sayTries('searching, $name', tries);
  }

  @override
  Widget build(BuildContext context) => GridView.builder(
    controller: _scroll,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
    ),
    itemCount: widget.shelf.length,
    itemBuilder: (context, at) => _Picture(
      load: () async {
        final name = _now;
        final clock = Stopwatch()..start();
        final bytes = await widget.engine.thumbnail(widget.shelf[at]);
        (_pictures[name] ??= []).add(clock.elapsedMilliseconds);
        return bytes;
      },
    ),
  );
}

class _Picture extends StatefulWidget {
  const _Picture({required this.load});

  final Future<Uint8List?> Function() load;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  late final Future<Uint8List?> _bytes = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _bytes,
    builder: (context, answer) => switch (answer.data) {
      final bytes? => Image.memory(bytes, fit: BoxFit.cover),
      null => const SizedBox.expand(),
    },
  );
}
