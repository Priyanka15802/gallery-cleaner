import 'package:contracts/contracts.dart';

import 'describe.dart';

/// What a speed run has seen, and the text that goes into `docs/BENCH.md`.
/// It holds counts, sizes and times only, never a name or a word from an image.
final class SpeedReport {
  String phone = 'unknown phone';
  String build = '';

  /// Images by where they came from.
  Map<MediaSource, int> counts = const <MediaSource, int>{};

  /// Where the space is, as the search has saved it.
  Map<MediaSource, PlaceSummary> space = const <MediaSource, PlaceSummary>{};

  /// How long that answer took, right after the list was complete.
  Duration? spaceTook;

  /// Null when the person has not allowed all videos.
  PlaceSummary? chatVideos;

  /// Every step of the scan, with the time since it began.
  final List<({Duration at, ScanProgress progress})> steps =
      <({Duration at, ScanProgress progress})>[];

  /// When small pictures were ready to pass by, the first three.
  final List<Duration> glimpses = <Duration>[];

  /// When a shelf other than Kept safe had something on it.
  Duration? firstShelf;

  /// When the shelf Exact copies had something on it.
  Duration? firstCopies;

  /// The time that each part of the scan took, by its name.
  Map<String, ({int count, Duration time})> parts =
      const <String, ({int count, Duration time})>{};

  /// When each part was done first and last, by its name.
  Map<String, ({Duration first, Duration last})> moments =
      const <String, ({Duration first, Duration last})>{};

  /// Why images were not ticked, in numbers.
  String ticks = '';

  /// Milliseconds per image with one, two and three readers.
  Map<int, double> readers = const <int, double>{};

  int memorySamples = 0;
  int mostMemory = 0;

  /// What held the memory when it was looked at last, about when it was most.
  Map<String, int> memorySplit = const <String, int>{};

  /// The most memory in use up to each thousandth image.
  final List<int> memoryByThousand = <int>[];

  /// The memory that Google Play judges an app by, every few seconds.
  final List<int> countedOpen = <int>[];
  final List<int> countedBehind = <int>[];

  /// What Google allows on this phone.
  ({int open, int behind})? allowed;
  int frames = 0;
  int lateFrames = 0;
  Duration slowestFrame = Duration.zero;
  int timesLeft = 0;

  /// Steps while the search spared a warm or nearly empty phone.
  int stepsSpared = 0;

  /// How many ticked images a person should soon have in front of them.
  static const int firstTicks = 50;

  /// As in `docs/PRODUCT.md`.
  static const int targetImages = 3000;

  void sawMemory(int bytes) {
    memorySamples++;
    if (bytes > mostMemory) mostMemory = bytes;
    final progress = steps.lastOrNull?.progress;
    final isListing =
        progress == null ||
        progress.stage == ScanStage.listing ||
        progress.stage == ScanStage.copies;
    final thousands = isListing ? 0 : progress.done ~/ 1000;
    while (memoryByThousand.length < thousands) {
      memoryByThousand.add(mostMemory);
    }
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

  /// They are all read before the rest, those from WhatsApp and Telegram mixed.
  int get _chat => _whatsapp + (counts[MediaSource.telegram] ?? 0);

  /// Photos from the camera count as done before anything is opened.
  int get _camera => counts[MediaSource.camera] ?? 0;

  /// When the first [count] images had been opened. Chat images come first.
  Duration? _readAt(int count) {
    for (final (:at, :progress) in steps) {
      final isReading =
          progress.stage == ScanStage.reading ||
          progress.stage == ScanStage.done;
      if (isReading && progress.done - _camera >= count) return at;
    }
    return null;
  }

  /// On an iPhone the names in the list take long, and no image is opened before
  /// it is complete.
  String get _listLine {
    final whole = steps
        .where(
          (s) => const <ScanStage>{
            ScanStage.copies,
            ScanStage.reading,
            ScanStage.done,
          }.contains(s.progress.stage),
        )
        .firstOrNull;
    if (whole != null) {
      return 'List complete: ${describeLong(whole.at)}, '
          '${whole.progress.total} images';
    }
    final (:at, :progress) = steps.lastWhere(
      (s) => s.progress.stage == ScanStage.listing,
      orElse: () => steps.last,
    );
    return 'List complete: no, ${progress.total} images after '
        '${describeLong(at)}';
  }

  String get _chatLine {
    if (_chat == 0) return 'Chat images read: there are none';
    final count = _chat < targetImages ? _chat : targetImages;
    final time = _readAt(count);
    if (time == null) return 'Chat images read: stopped before $count';
    final line = '$count chat images read after ${describeLong(time)}';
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
    return <String>[
      'Speed run on $phone',
      build,
      if (end == null)
        'Nothing has happened yet'
      else ...[
        'Ended: ${end.progress.stage.name}, ${end.progress.done} of '
            '${end.progress.total} after ${describeLong(end.at)}',
        '$_all images: $_whatsapp from WhatsApp, $_camera from the camera',
        if (space.isNotEmpty) ...[
          'Where the space is${switch (spaceTook) {
            final took? => ', known ${describeTime(took)} after the list',
            null => '',
          }}:',
          for (final source in MediaSource.values)
            if (space[source] case final place?)
              '  ${source.name}: ${describePlace(place)}',
          switch (chatVideos) {
            final videos? => '  videos from chats: ${describePlace(videos)}',
            null => '  videos from chats: not allowed to look',
          },
        ],
        _listLine,
        'First number of images: ${_orNever(_numberAt)} (target 1 s)',
        'First three pictures passing by: ${glimpses.isEmpty ? 'none' : glimpses.map(describeLong).join(', ')} (target 2 s)',
        'First shelf: ${_orNever(firstShelf)} (target 10 s)',
        'First exact copies: ${_orNever(firstCopies)}',
        'First ticked image: ${_orNever(_tickedAt(1))}',
        'First $firstTicks ticked images: ${_orNever(_tickedAt(firstTicks))}',
        _chatLine,
        memorySamples == 0
            ? 'Most memory: not known'
            : 'Most memory: ${describeSize(mostMemory)} (target 300 MB)',
        if (memorySplit.isNotEmpty)
          'Of it: ${memorySplit.entries.map((kind) => '${kind.key} ${describeSize(kind.value)}').join(', ')}',
        if (memoryByThousand.isNotEmpty)
          'Most memory up to each 1000 images: '
              '${memoryByThousand.map(describeSize).join(', ')}',
        if (countedOpen.isNotEmpty || countedBehind.isNotEmpty) ...[
          'Memory as Google Play counts it, anonymous and swapped:',
          '  app open: ${_counted(countedOpen, allowed?.open)}',
          '  behind other apps: ${_counted(countedBehind, allowed?.behind)}',
        ],
        if (frames > 0)
          'Screen: $frames frames, $lateFrames late, slowest '
              '${slowestFrame.inMilliseconds} ms',
        if (timesLeft > 0)
          'NOT VALID as a speed: the app was left $timesLeft times'
              ' during the run',
        if (stepsSpared > 0)
          'NOT AT FULL SPEED: at $stepsSpared of ${steps.length} steps the '
              'phone was warm or its battery low',
        for (final MapEntry(key: count, value: time) in readers.entries)
          'Reading words with $count at once: ${time.toStringAsFixed(0)} ms '
              'per image',
        if (moments.isNotEmpty) ...[
          'Done first and last, after the start:',
          for (final MapEntry(key: name, :value) in moments.entries)
            '  $name: ${describeLong(value.first)}, ${describeLong(value.last)}',
        ],
        'Time spent, several images at once:',
        for (final MapEntry(key: name, value: part) in parts.entries)
          '  $name: ${part.count} times, '
              '${(part.time.inMicroseconds / 1000 / part.count).toStringAsFixed(1)}'
              ' ms each',
        if (ticks.isNotEmpty) ticks,
      ],
    ].join('\n');
  }

  /// When the screen could say how many images there are so far.
  Duration? get _numberAt =>
      steps.where((s) => s.progress.total > 0).firstOrNull?.at;

  /// When [count] images were ticked.
  Duration? _tickedAt(int count) =>
      steps.where((s) => s.progress.foundCount >= count).firstOrNull?.at;

  static String _counted(List<int> looks, int? limit) {
    if (looks.isEmpty) return 'not measured';
    final sorted = looks.toList()..sort();
    // Google takes the 90th percentile too, but of all people's phones.
    final most = sorted[(sorted.length * 0.9).ceil() - 1];
    return 'most ${describeSize(sorted.last)}, 9 of 10 looks up to '
        '${describeSize(most)}, '
        '${limit == null ? 'no limit on this phone' : 'limit ${describeSize(limit)}'}';
  }

  static String _orNever(Duration? time) =>
      time == null ? 'none' : describeLong(time);
}
