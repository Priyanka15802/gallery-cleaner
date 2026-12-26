/// What a scan spends its time on.
enum ScanPart {
  list('save a page of the list'),
  files('compare a file of equal size'),
  look('open, and look for faces'),
  words('open, and read words'),
  paper('open, and read the upper part of a paper'),
  again('knew the words from the same picture'),
  closer('look again for people'),
  measure('measure the preview'),
  save('decide and save a few images'),
  copies('find changed copies'),
  rest('rest, because the phone is hot or its battery low');

  const ScanPart(this.label);

  final String label;
}

/// How long each part of a scan took. Several images are open at once, so the
/// parts add up to more than the scan itself.
final class ScanTimes {
  final Map<ScanPart, ({int count, Duration time})> _parts =
      <ScanPart, ({int count, Duration time})>{};

  Map<String, ({int count, Duration time})> get byLabel => {
    for (final part in ScanPart.values) part.label: ?_parts[part],
  };

  /// Something that takes no time worth measuring.
  void count(ScanPart part) {
    final before = _parts[part] ?? (count: 0, time: Duration.zero);
    _parts[part] = (count: before.count + 1, time: before.time);
  }

  /// Includes the time that the work waits for its turn.
  Future<T> measure<T>(ScanPart part, Future<T> Function() work) async {
    final clock = Stopwatch()..start();
    try {
      return await work();
    } finally {
      final before = _parts[part] ?? (count: 0, time: Duration.zero);
      _parts[part] = (
        count: before.count + 1,
        time: before.time + clock.elapsed,
      );
    }
  }
}
