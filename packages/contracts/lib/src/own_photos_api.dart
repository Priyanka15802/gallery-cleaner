import 'models.dart';

/// One of the person's own photos from the camera.
final class OwnShot {
  const OwnShot({required this.finding, this.goesWithOthers = false});

  /// Never ticked in advance.
  final Finding finding;

  /// Whether one tap for many photos may tick this one too. False for a
  /// favourite, an edited photo and one that was brought back from the bin.
  /// Among the blurred ones also false for a photo with a person on it, and
  /// until that is known. It can still miss somebody, so never say that nobody
  /// is on the others. Such a photo can only be ticked by itself.
  final bool goesWithOthers;
}

/// Several shots of one moment.
final class AlikeGroup {
  const AlikeGroup({required this.key, required this.shots});

  /// Stays the same for as long as the group has the same photos.
  final String key;

  /// At least two, the sharpest first. That one is the one to keep, so one tap
  /// for the group ticks only the others, and of them those that
  /// [OwnShot.goesWithOthers] allows.
  final List<OwnShot> shots;
}

final class AlikeSummary {
  const AlikeSummary({
    required this.groups,
    required this.count,
    required this.bytes,
  });

  final int groups;

  /// The photos beside the first one of each group.
  final int count;
  final int bytes;
}

final class BlurredSummary {
  const BlurredSummary({required this.count, required this.bytes});

  final int count;
  final int bytes;
}

/// How far the look at the person's own photos has come.
final class OwnPhotosLook {
  const OwnPhotosLook({required this.done, required this.total});

  final int done;
  final int total;
}

/// The person's own photos that they may not need: several shots of one moment,
/// and photos that are blurred or dark. They are on no shelf, and nothing here
/// is ever ticked in advance. The same object is also the `EngineApi`.
///
/// `EngineApi.keep`, `moveToBin` and `thumbnail` work with these ids as with
/// any other. A photo that was kept is no longer offered. A paper that was
/// photographed never is.
abstract interface class OwnPhotosApi {
  /// Looks at the photos from the camera for as long as somebody listens, the
  /// newest first, and tells at once and then from time to time how far it is.
  /// Ends when it has seen all of them, or when it cannot go on.
  ///
  /// Listen once a search is over. It never works beside one, so that the
  /// search does not become slower. Several may listen to calls of their own,
  /// and it is still one look. What it has seen is remembered.
  Stream<OwnPhotosLook> lookAtOwnPhotos();

  /// Grows while that look goes on, like all of the following.
  Future<AlikeSummary> alikeSummary();

  /// The newest group first. [offset] and [limit] count groups.
  Future<List<AlikeGroup>> alikePhotos({int offset = 0, int limit = 60});

  /// Without those that are in a group of [alikePhotos].
  Future<BlurredSummary> blurredSummary();

  /// Oldest first.
  Future<List<OwnShot>> blurredPhotos({int offset = 0, int limit = 120});
}
