import 'models.dart';

final class ScreenshotSummary {
  const ScreenshotSummary({
    required this.count,
    required this.bytes,
    this.keptSafeCount = 0,
  });

  /// Without the ones that are kept safe.
  final int count;
  final int bytes;

  /// Screenshots of papers, bills, tickets and the like. They are never offered.
  final int keptSafeCount;
}

/// Screenshots that are on no other shelf. Nothing here is ever ticked in
/// advance. The same object is also the `EngineApi`. Track A implements it,
/// Track B calls it.
abstract interface class ScreenshotApi {
  /// Complete once a search has finished.
  Future<ScreenshotSummary> screenshotSummary();

  /// Oldest first, and without the ones that are kept safe. `EngineApi.keep`,
  /// `moveToBin` and `thumbnail` work with these ids as with any other.
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120});
}
