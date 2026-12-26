import 'models.dart';

/// One of the person's own photos, to show after a clean. The same object is
/// also the `EngineApi`. Track A implements it, Track B calls it.
abstract interface class MemoryApi {
  /// A photo that this phone's camera took within three days of [day], one year
  /// or more before it, or null. One with people in it comes first.
  ///
  /// Never a picture from a chat, a screenshot, a paper or anything in the bin.
  /// [without] are the ones that the person did not want to see.
  Future<MediaItem?> ownPhoto(
    DateTime day, {
    Set<String> without = const <String>{},
  });
}
