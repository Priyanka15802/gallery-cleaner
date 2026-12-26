import 'models.dart';

/// How much room the images from one place take on the phone.
final class PlaceSummary {
  const PlaceSummary({required this.count, required this.bytes});

  final int count;
  final int bytes;
}

/// Where the space is, known from the list alone, before any image is opened.
/// The same object is also the `EngineApi`. Track A implements it, Track B
/// calls it.
abstract interface class SpaceApi {
  /// Like `OverviewApi.imagesBySource`, and with sizes. Videos are not in it.
  Future<Map<MediaSource, PlaceSummary>> spaceBySource();
}
