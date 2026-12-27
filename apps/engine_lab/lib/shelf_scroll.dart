import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'describe.dart';

/// The fullest shelf as a grid of small pictures, as the app shows it. Scrolls by
/// itself, and says how smoothly that went.
class ShelfScroll extends StatefulWidget {
  const ShelfScroll({required this.engine, super.key});

  final RealEngine engine;

  @override
  State<ShelfScroll> createState() => ShelfScrollState();
}

class ShelfScrollState extends State<ShelfScroll> {
  static const Duration _time = Duration(seconds: 15);
  static const Duration _oneWay = Duration(seconds: 3);

  final ScrollController _scroll = ScrollController();
  final List<Duration> _waits = <Duration>[];
  List<Finding> _shown = const <Finding>[];

  /// Of a new grid each time, so that no picture is there already.
  int _turn = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<Uint8List?> _picture(String id) async {
    final clock = Stopwatch()..start();
    final picture = await widget.engine.thumbnail(id);
    _waits.add(clock.elapsed);
    return picture;
  }

  /// Null when no shelf has anything on it.
  Future<String?> scroll() async {
    final clock = Stopwatch()..start();
    var fullest = (shelf: Shelf.values.first, count: 0);
    for (final ShelfSummary(:shelf, :count) in await widget.engine.shelves()) {
      if (count > fullest.count) fullest = (shelf: shelf, count: count);
    }
    if (fullest.count == 0) return null;
    final found = await widget.engine.findings(fullest.shelf);
    final opened = clock.elapsed;
    if (!mounted) return null;
    setState(() {
      _turn++;
      _shown = found;
    });
    await SchedulerBinding.instance.endOfFrame;

    final work = <Duration>[];
    void sawFrames(List<FrameTiming> timings) => work.addAll(<Duration>[
      for (final frame in timings)
        frame.buildDuration > frame.rasterDuration
            ? frame.buildDuration
            : frame.rasterDuration,
    ]);
    _waits.clear();
    SchedulerBinding.instance.addTimingsCallback(sawFrames);
    clock.reset();
    var isDown = false;
    while (clock.elapsed < _time && mounted) {
      isDown = !isDown;
      await _scroll.animateTo(
        isDown ? _scroll.position.maxScrollExtent : 0,
        duration: _oneWay,
        curve: Curves.linear,
      );
    }
    // Flutter hands them over about once a second.
    await Future<void>.delayed(const Duration(seconds: 2));
    SchedulerBinding.instance.removeTimingsCallback(sawFrames);
    if (mounted) setState(() => _shown = const <Finding>[]);
    int slowerThan(int limit) =>
        work.where((time) => time.inMilliseconds > limit).length;
    return '${found.length} pictures, opened in ${describeTime(opened)}, '
        '${work.length} frames in ${_time.inSeconds} s, '
        '${slowerThan(16)} over 16 ms, ${slowerThan(100)} over 100 ms, '
        'half up to ${_ofAll(work, 0.5)}, 9 of 10 up to ${_ofAll(work, 0.9)}, '
        'slowest ${_ofAll(work, 1)}; ${_waits.length} pictures came, '
        'half within ${_ofAll(_waits, 0.5)}, 9 of 10 within '
        '${_ofAll(_waits, 0.9)}';
  }

  static String _ofAll(List<Duration> times, double share) {
    if (times.isEmpty) return 'none';
    final sorted = times.toList()..sort();
    return describeTime(sorted[(sorted.length * share).ceil() - 1]);
  }

  @override
  Widget build(BuildContext context) => GridView.builder(
    key: ValueKey(_turn),
    controller: _scroll,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
    ),
    itemCount: _shown.length,
    itemBuilder: (_, place) => _Picture(
      key: ValueKey(_shown[place].item.id),
      load: () => _picture(_shown[place].item.id),
    ),
  );
}

class _Picture extends StatefulWidget {
  const _Picture({required this.load, super.key});

  final Future<Uint8List?> Function() load;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  late final Future<Uint8List?> _loaded = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _loaded,
    builder: (_, picture) => switch (picture.data) {
      final bytes? => Image.memory(bytes, fit: BoxFit.cover),
      null => const ColoredBox(color: Color(0xFFDDDDDD)),
    },
  );
}
