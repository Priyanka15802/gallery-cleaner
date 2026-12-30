import 'engine_api.dart';
import 'models.dart';

/// The person's videos, a part of Pro. The same object is also the
/// [EngineApi], so [EngineApi.thumbnail], [EngineApi.moveToBin],
/// [EngineApi.restoreFromBin], [EngineApi.keep] and the rest take a video's id
/// too, and [EngineApi.cancelScan] stops [scanVideos].
///
/// Videos are never on a shelf of [EngineApi.shelves].
abstract interface class VideoApi {
  /// Android 13 and later keep videos apart from photos, so this can differ
  /// from [EngineApi.access].
  Future<PhotoAccess> videoAccess();

  /// Shows the system's question if it still can, then returns the answer.
  /// Call it when the person opens their videos, not before.
  Future<PhotoAccess> requestVideoAccess();

  /// Lists the videos, then finds the ones that are on the phone more than
  /// once. [videos] can be read while it is still running.
  Stream<ScanProgress> scanVideos();

  Future<VideoSummary> videoSummary();

  /// Largest first. An exact copy is on [Shelf.copies], a guarded video on
  /// [Shelf.protected], and every other one on [Shelf.notSure], also one
  /// that looks like a greeting on a few still pictures. That one has
  /// [Reason.greetingText], [Reason.festivalText], [Reason.birthdayText] or
  /// [Reason.quoteText]. Only an exact copy can be ticked in advance, and never
  /// the best one.
  Future<List<Finding>> videos({int offset = 0, int limit = 120});
}
