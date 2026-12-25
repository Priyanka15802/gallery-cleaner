import 'models.dart';

/// What is in the gallery, known from the list alone. No image has to be
/// opened for it, so the first seconds of a search already have something to
/// tell. The same object is also the `EngineApi`.
abstract interface class OverviewApi {
  /// How many images came from each place, as far as they are listed. Like
  /// `EngineApi.shelves` it can be read while a scan is running, and it is
  /// complete once the scan has left [ScanStage.listing]. A place without
  /// images is left out, and what is in the bin does not count.
  Future<Map<MediaSource, int>> imagesBySource();
}
