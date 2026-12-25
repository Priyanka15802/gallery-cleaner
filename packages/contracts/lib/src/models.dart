/// Where a found item is shown.
enum Shelf {
  goodMorning,
  copies,
  festivals,
  birthdays,
  quotes,

  /// Images of faith, from any religion. Never ticked for the person.
  devotional,

  /// The engine is not confident. Never ticked for the person.
  notSure,

  /// Kept safe: documents, bills, tickets, medical papers, real photos.
  protected,
}

enum MediaSource {
  whatsapp,
  whatsappBusiness,
  telegram,
  instagram,
  screenshot,
  camera,
  download,
  other,
}

/// Why an item was picked. The app turns these into words for the person.
enum Reason {
  receivedOnChat,
  greetingText,
  festivalText,
  birthdayText,
  quoteText,
  devotionalText,
  sameImageAgain,
  designedCard,
  noCameraDetails,
}

/// Why an item must not be ticked in advance. A guard always beats a reason.
enum Guard {
  takenWithCamera,
  favourite,
  faceInPhoto,
  document,
  bill,
  ticket,
  medical,
  keptByUser,
}

enum PhotoAccess {
  notAsked,
  full,

  /// Android 14 and later, and iPhone: the person shared only some photos.
  selectedOnly,
  denied,

  /// The system will not ask again. Send the person to system settings.
  blocked,
}

enum ScanStage { listing, copies, reading, done, cancelled, failed }

/// Why a search rests for a while.
enum ScanRest {
  /// Until the phone has cooled down.
  phoneIsHot,

  /// Until the phone charges.
  batteryIsLow,
}

final class MediaItem {
  const MediaItem({
    required this.id,
    required this.source,
    required this.bytes,
    required this.width,
    required this.height,
    required this.addedAt,
    this.isVideo = false,
  });

  /// Stable id from the phone's photo library. Never a file path.
  final String id;
  final MediaSource source;
  final int bytes;
  final int width;
  final int height;
  final DateTime addedAt;
  final bool isVideo;
}

final class Finding {
  const Finding({
    required this.item,
    required this.shelf,
    required this.confidence,
    this.reasons = const <Reason>[],
    this.guards = const <Guard>[],
    this.copyGroup,
    this.isBestCopy = false,
    this.festivalKey,
  });

  /// Items at or above this confidence may be ticked in advance.
  static const int tickFrom = 80;

  final MediaItem item;
  final Shelf shelf;

  /// 0 to 100.
  final int confidence;
  final List<Reason> reasons;
  final List<Guard> guards;

  /// Same value for every copy of one image.
  final String? copyGroup;

  /// The copy we keep. Never ticked.
  final bool isBestCopy;

  /// For example `diwali-2026`. Only on the festivals shelf.
  final String? festivalKey;

  /// The only rule for ticking an item before the person has looked at it.
  bool get tickedInAdvance {
    if (guards.isNotEmpty || isBestCopy || confidence < tickFrom) return false;
    return switch (shelf) {
      Shelf.devotional || Shelf.notSure || Shelf.protected => false,
      _ => true,
    };
  }

  Finding withGuard(Guard guard) => Finding(
        item: item,
        shelf: shelf,
        confidence: confidence,
        reasons: reasons,
        guards: guards.contains(guard) ? guards : <Guard>[...guards, guard],
        copyGroup: copyGroup,
        isBestCopy: isBestCopy,
        festivalKey: festivalKey,
      );
}

final class ShelfSummary {
  const ShelfSummary({
    required this.shelf,
    required this.count,
    required this.bytes,
    required this.tickedCount,
    required this.tickedBytes,
    required this.coverIds,
  });

  final Shelf shelf;
  final int count;
  final int bytes;
  final int tickedCount;
  final int tickedBytes;

  /// Up to four item ids for the tile's preview.
  final List<String> coverIds;
}

/// Every video that is still in the gallery.
final class VideoSummary {
  const VideoSummary({
    required this.count,
    required this.bytes,
    required this.tickedCount,
    required this.tickedBytes,
  });

  final int count;
  final int bytes;
  final int tickedCount;
  final int tickedBytes;
}

final class FestivalSummary {
  const FestivalSummary({
    required this.key,
    required this.count,
    required this.bytes,
  });

  final String key;
  final int count;
  final int bytes;
}

final class ScanProgress {
  const ScanProgress({
    required this.stage,
    required this.done,
    required this.total,
    required this.foundCount,
    required this.foundBytes,
    this.rest,
  });

  final ScanStage stage;
  final int done;
  final int total;
  final int foundCount;
  final int foundBytes;

  /// Why nothing is read at the moment. Null while the search is working. It
  /// goes on by itself, and [stage] stays what it was.
  final ScanRest? rest;

  bool get isFinished => switch (stage) {
        ScanStage.done || ScanStage.cancelled || ScanStage.failed => true,
        _ => false,
      };
}

/// The outcome of moving, restoring or permanently deleting items.
final class BinResult {
  const BinResult({
    required this.changedIds,
    required this.failedIds,
    required this.bytes,
    this.cancelledByPerson = false,
  });

  static const BinResult cancelled = BinResult(
    changedIds: <String>[],
    failedIds: <String>[],
    bytes: 0,
    cancelledByPerson: true,
  );

  final List<String> changedIds;
  final List<String> failedIds;
  final int bytes;

  /// The person said no in the phone's own confirmation box.
  final bool cancelledByPerson;
}

final class BinState {
  const BinState({
    required this.count,
    required this.bytes,
    required this.canRestoreInApp,
    required this.canEmptyInApp,
  });

  /// Items this app moved to the bin that are still there.
  final int count;

  /// Space that is NOT free yet. It frees up only when the bin is emptied.
  final int bytes;

  /// False on iPhone. Show the steps for the Photos app instead.
  final bool canRestoreInApp;
  final bool canEmptyInApp;
}
