import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_memory.dart';
import 'describe.dart';
import 'memory_split.dart';
import 'speed_report.dart';

/// Scans the whole gallery afresh and measures it against the targets in
/// `docs/PRODUCT.md`. Moves and deletes nothing.
class SpeedPage extends StatefulWidget {
  const SpeedPage({required this.engine, this.startNow = false, super.key});

  final RealEngine engine;

  /// Begins without a tap and prints the result to the system log, for
  /// `tool/speed_on_emulator.sh`. Nothing moves on the screen then: an emulator
  /// draws with the processor, and that would nearly double the time.
  final bool startNow;

  /// The script leaves this file when it wants a run.
  static final File _wish = File(
    '/data/user/0/app.shuddhify.engine_lab/files/speed-run',
  );
  static bool get isWanted => _wish.existsSync();

  /// The script wants to know only how the search begins. The file then says
  /// after how many seconds to stop.
  static Duration? get _onlyFirst {
    final seconds = isWanted ? int.tryParse(_wish.readAsStringSync()) : null;
    return seconds == null ? null : Duration(seconds: seconds);
  }

  /// About as long as a person needs to read the question about photos and to
  /// answer it.
  static const Duration _reading = Duration(seconds: 5);

  @override
  State<SpeedPage> createState() => _SpeedPageState();
}

class _SpeedPageState extends State<SpeedPage> {
  SpeedReport? _report;
  bool _isRunning = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (widget.startNow) unawaited(_start());
  }

  @override
  void dispose() {
    if (_isRunning) unawaited(widget.engine.cancelScan());
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _isRunning = true;
      _problem = null;
    });
    final onlyFirst = widget.startNow ? SpeedPage._onlyFirst : null;
    try {
      final asked = widget.engine.requestAccess();
      if (onlyFirst != null) await Future<void>.delayed(SpeedPage._reading);
      final access = await asked;
      if (access != PhotoAccess.full && access != PhotoAccess.selectedOnly) {
        throw StateError('It may not see the photos: ${access.name}');
      }
      final report = SpeedReport()
        ..phone = await widget.engine.describePhone()
        ..build = await _describeBuild();
      if (!mounted) return;
      setState(() => _report = report);
      await _measure(report, onlyFirst);
      if (widget.startNow) _print('$report\nfinished');
    } catch (error) {
      if (widget.startNow) _print('failed: $error');
      _problem = '$error';
    } finally {
      _isRunning = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _measure(SpeedReport report, Duration? onlyFirst) async {
    final view = View.of(context);
    final budget = Duration(
      microseconds: (1000000 / view.display.refreshRate).round(),
    );
    void sawFrames(List<FrameTiming> timings) {
      for (final frame in timings) {
        final build = frame.buildDuration, raster = frame.rasterDuration;
        report.sawFrame(build > raster ? build : raster, budget);
      }
    }

    report.allowed = readAllowedByGoogle();
    var isBehind = false;
    final listener = AppLifecycleListener(
      onHide: () {
        report.timesLeft++;
        isBehind = true;
      },
      onShow: () => isBehind = false,
    );
    var splitAt = 0;
    final memory = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (readCountedByGoogle() case final counted?) {
        (isBehind ? report.countedBehind : report.countedOpen).add(counted);
      }
      final bytes = await _memoryInUse();
      if (bytes == null) return;
      // Adding up each kind takes longer, so only when it has grown clearly.
      final hasGrown = bytes > splitAt + 10000000;
      report.sawMemory(bytes);
      if (!hasGrown) return;
      splitAt = bytes;
      report.memorySplit = await _memorySplit();
    });
    if (!widget.startNow) {
      SchedulerBinding.instance.addTimingsCallback(sawFrames);
    }
    StreamSubscription<String>? looking;
    try {
      final clock = Stopwatch()..start();
      // As the app does it, three at a time.
      var asked = 0;
      looking = widget.engine.lookingAt.listen((id) async {
        if (asked + report.glimpses.length >= 3) return;
        asked++;
        final small = await widget.engine.thumbnail(id, size: 64);
        asked--;
        if (small != null) report.glimpses.add(clock.elapsed);
        // Nothing more to measure, and nobody who looks.
        if (report.glimpses.length >= 3) await looking?.cancel();
      });
      await for (final progress in widget.engine.scan(fresh: true)) {
        final at = clock.elapsed;
        report.steps.add((at: at, progress: progress));
        if (widget.engine.pace != Pace.full) report.stepsSpared++;
        if (report.spaceTook == null && progress.stage != ScanStage.listing) {
          await widget.engine.spaceBySource();
          report.spaceTook = clock.elapsed - at;
        }
        if ((report.firstShelf == null || report.firstCopies == null) &&
            progress.total > 0) {
          final shelves = await widget.engine.shelves();
          if (shelves.any((s) => s.shelf == Shelf.copies)) {
            report.firstCopies ??= clock.elapsed;
          }
          if (shelves.any((s) => s.shelf != Shelf.protected)) {
            report.firstShelf ??= clock.elapsed;
          }
        }
        if (onlyFirst != null && clock.elapsed > onlyFirst) {
          await widget.engine.cancelScan();
        }
        if (mounted) setState(() {});
      }
    } finally {
      await looking?.cancel();
      SchedulerBinding.instance.removeTimingsCallback(sawFrames);
      memory.cancel();
      listener.dispose();
    }
    // The script then brings the app back: Android would soon let it sleep.
    if (widget.startNow) _print('searched');
    report
      ..parts = widget.engine.scanTimes
      ..moments = widget.engine.scanMoments;
    if (onlyFirst != null) return;
    report
      ..space = await widget.engine.spaceBySource()
      ..chatVideos = await widget.engine.chatVideos()
      ..ticks = await widget.engine.explainTicks();
    if (defaultTargetPlatform == TargetPlatform.android) {
      report.readers = await widget.engine.compareReaders();
    }
    // Afterwards, because counting before would make the scan's own list quick.
    report.counts = await widget.engine.countBySource().last;
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final last = report?.steps.lastOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Speed run')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const Text(
              'Reads every image and measures how long it takes. It moves and '
              'deletes nothing. Keep this screen open until it says Finished. '
              'With many images that can take an hour. Stop shows the numbers '
              'so far. After ten minutes they already say why images were '
              'not ticked.',
            ),
            const SizedBox(height: 16),
            if (_isRunning) ...[
              // Something that moves, so that a late frame would be seen.
              if (!widget.startNow)
                const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 16),
              if (last != null)
                Text(
                  last.progress.stage == ScanStage.done ||
                          last.progress.stage == ScanStage.cancelled
                      ? 'One last comparison'
                      : '${describe(last.progress)}, ${describeLong(last.at)}',
                ),
              FilledButton(
                onPressed: widget.engine.cancelScan,
                child: const Text('Stop'),
              ),
            ] else
              FilledButton(onPressed: _start, child: const Text('Start')),
            if (_problem case final problem?)
              Text(
                problem,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (report != null && last != null && !_isRunning) ...[
              const SizedBox(height: 16),
              Text('Finished', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              SelectableText('$report'),
              FilledButton(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: '$report')),
                child: const Text('Copy the numbers'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// The script reads this from the system log.
void _print(String text) {
  for (final line in text.split('\n')) {
    // ignore: avoid_print
    print('SPEED_RUN $line');
  }
}

Future<String> _describeBuild() async {
  const kind = kReleaseMode
      ? 'Release build'
      : kProfileMode
      ? 'Profile build'
      : 'DEBUG BUILD, much slower than the real app';
  return '$kind, ${Platform.numberOfProcessors} processors';
}

/// This app's share of the phone's memory, as Android counts it. Null where
/// the phone does not say. Away from the screen's own thread, because the
/// system takes a moment to add it up.
Future<int?> _memoryInUse() => Isolate.run(() {
  try {
    final text = File('/proc/self/smaps_rollup').readAsStringSync();
    final kilobytes = RegExp(
      r'^Pss:\s+(\d+)',
      multiLine: true,
    ).firstMatch(text)?.group(1);
    return kilobytes == null ? null : int.parse(kilobytes) * 1024;
  } on FileSystemException {
    return null;
  }
});

/// What holds that memory. Empty where the phone does not say.
Future<Map<String, int>> _memorySplit() => Isolate.run(() {
  try {
    return splitMemory(File('/proc/self/smaps').readAsStringSync());
  } on FileSystemException {
    return const <String, int>{};
  }
});
