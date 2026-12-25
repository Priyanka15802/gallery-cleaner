import 'package:contracts/contracts.dart';

import 'describe.dart';

/// What a speed run has seen, and the text that goes into `docs/BENCH.md`.
/// It holds counts, sizes and times only, never a name or a word from an image.
final class SpeedReport {
  String phone = 'unknown phone';
  String build = '';

  /// Images by where they came from.
  Map<MediaSource, int> counts = const <MediaSource, int>{};

  /// Every step of the scan, with the time since it began.
  final List<({Duration at, ScanProgress progress})> steps =
      <({Duration at, ScanProgress progress})>[];

  /// When a shelf other than Kept safe had something on it.
  Duration? firstShelf;

  /// The time that each part of the scan took, by its name.
  Map<String, ({int count, Duration time})> parts =
      const <String, ({int count, Duration time})>{};

  /// Milliseconds per image with one, two and three readers.
  Map<int, double> readers = const <int, double>{};

  int memorySamples = 0;
  int mostMemory = 0;
  int frames = 0;
  int lateFrames = 0;
  Duration slowestFrame = Duration.zero;
  int timesLeft = 0;

  /// As in `docs/PRODUCT.md`.
  static const int targetImages = 3000;

  void sawMemory(int bytes) {
    memorySamples++;
    if (bytes > mostMemory) mostMemory = bytes;
  }

  void sawFrame(Duration work, Duration budget) {
    frames++;
    if (work > budget) lateFrames++;
    if (work > slowestFrame) slowestFrame = work;
  }

  int get _all => counts.values.fold(0, (sum, n) => sum + n);

  int get _whatsapp =>
      (counts[MediaSource.whatsapp] ?? 0) +
      (counts[MediaSource.whatsappBusiness] ?? 0);

  /// Photos from the camera count as done before anything is opened.
  int get _camera => counts[MediaSource.camera] ?? 0;

  /// When the first [count] images had been opened. WhatsApp images come first.
  Duration? _readAt(int count) {
    for (final (:at, :progress) in steps) {
      final isReading =
          progress.stage == ScanStage.reading ||
          progress.stage == ScanStage.done;
      if (isReading && progress.done - _camera >= count) return at;
    }
    return null;
  }

  String get _whatsappLine {
    if (_whatsapp == 0) return 'WhatsApp images read: there are none';
    final count = _whatsapp < targetImages ? _whatsapp : targetImages;
    final time = _readAt(count);
    if (time == null) return 'WhatsApp images read: stopped before $count';
    final line = '$count WhatsApp images read after ${describeLong(time)}';
    if (count == targetImages) return '$line (target 5 min)';
    final start = steps
        .lastWhere(
          (s) => s.progress.stage == ScanStage.copies,
          orElse: () => steps.first,
        )
        .at;
    final pace = start + (time - start) * (targetImages / count);
    return '$line\nAt that pace $targetImages would take '
        '${describeLong(pace)} (target 5 min)';
  }

  @override
  String toString() {
    final end = steps.lastOrNull;
    final firstTicked = steps
        .where((s) => s.progress.foundCount > 0)
        .firstOrNull;
    return <String>[
      'Speed run on $phone',
      build,
      if (end == null)
        'Nothing has happened yet'
      else ...[
        'Ended: ${end.progress.stage.name}, ${end.progress.done} of '
            '${end.progress.total} after ${describeLong(end.at)}',
        '$_all images: $_whatsapp from WhatsApp, $_camera from the camera',
        'First shelf: ${_orNever(firstShelf)} (target 10 s)',
        'First ticked image: ${_orNever(firstTicked?.at)}',
        _whatsappLine,
        memorySamples == 0
            ? 'Most memory: not known'
            : 'Most memory: ${describeSize(mostMemory)} (target 300 MB)',
        if (frames > 0)
          'Screen: $frames frames, $lateFrames late, slowest '
              '${slowestFrame.inMilliseconds} ms',
        if (timesLeft > 0)
          'NOT VALID: the app was left $timesLeft times during the run',
        for (final MapEntry(key: count, value: time) in readers.entries)
          'Reading words with $count at once: ${time.toStringAsFixed(0)} ms '
              'per image',
        'Time spent, several images at once:',
        for (final MapEntry(key: name, value: part) in parts.entries)
          '  $name: ${part.count} times, '
              '${(part.time.inMicroseconds / 1000 / part.count).toStringAsFixed(1)}'
              ' ms each',
      ],
    ].join('\n');
  }

  static String _orNever(Duration? time) =>
      time == null ? 'none' : describeLong(time);
}
