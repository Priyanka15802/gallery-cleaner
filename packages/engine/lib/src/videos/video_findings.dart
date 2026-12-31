import 'package:contracts/contracts.dart';

import '../repeats/find_repeats.dart';

/// What is known about one video.
final class VideoFacts {
  const VideoFacts({
    required this.item,
    this.isFavourite = false,
    this.isInOwnAlbum = false,
    this.isKept = false,
    this.wasBroughtBack = false,
    this.contentKey,
    this.greeting,
    this.wasSeen = false,
  });

  final MediaItem item;
  final bool isFavourite;

  /// The person filed it in an album or a folder that they made.
  final bool isInOwnAlbum;

  /// The person said Keep.
  final bool isKept;

  /// The person took it out of the bin, so only they may tick it again.
  final bool wasBroughtBack;

  /// Equal only for files with equal bytes. Null when nobody has compared it.
  final String? contentKey;

  /// What kind of greeting it looks like on a few still pictures. Null when it
  /// looks like none, or nobody has looked.
  final Reason? greeting;

  /// Those pictures have been looked at, or cannot be opened.
  final bool wasSeen;

  /// Whether its still pictures may be looked at. Never those of a video that
  /// did not come through a chat, or that is kept safe anyway.
  bool get mayBeSeen => _chats.contains(item.source) && guards.isEmpty;

  bool get isFromCamera => item.source == MediaSource.camera;

  List<Guard> get guards => <Guard>[
    if (isFromCamera) Guard.takenWithCamera,
    if (isFavourite) Guard.favourite,
    if (isKept || isInOwnAlbum) Guard.keptByUser,
  ];
}

/// Decides what to say about every video, the largest first.
///
/// Of what a video shows, at most a few still pictures are known. So only an
/// extra copy with exactly the same bytes can be ticked, and every other video
/// is only shown, also one that looks like a greeting.
List<Finding> videoFindings(List<VideoFacts> videos) {
  final byContent = <String, List<VideoFacts>>{};
  for (final video in videos) {
    final key = video.contentKey;
    // As with photos, the person's own recordings are never in a group.
    if (key == null || video.isFromCamera) continue;
    byContent.putIfAbsent(key, () => <VideoFacts>[]).add(video);
  }
  final bestOf = <String, String>{};
  for (final copies in byContent.values) {
    if (copies.length < 2) continue;
    copies.sort(_compareForKeeping);
    for (final copy in copies) {
      bestOf[copy.item.id] = copies.first.item.id;
    }
  }
  return <Finding>[
    for (final video in videos) _finding(video, bestOf[video.item.id]),
  ]..sort(_largestFirst);
}

Finding _finding(VideoFacts video, String? best) {
  final item = video.item;
  final guards = video.guards;
  return Finding(
    item: item,
    shelf: guards.isNotEmpty
        ? Shelf.protected
        : best != null
        ? Shelf.copies
        : Shelf.notSure,
    confidence: guards.isEmpty && best == null
        ? 40
        : video.wasBroughtBack
        ? Finding.tickFrom - 5
        : 95,
    reasons: <Reason>[
      if (_chats.contains(item.source)) Reason.receivedOnChat,
      // One tap ticks all greetings, but never one that came back from the bin.
      if (guards.isEmpty && !video.wasBroughtBack) ?video.greeting,
      if (best != null) Reason.sameImageAgain,
    ],
    guards: guards,
    copyGroup: best,
    isBestCopy: best == item.id,
  );
}

const Set<MediaSource> _chats = <MediaSource>{
  MediaSource.whatsapp,
  MediaSource.whatsappBusiness,
  MediaSource.telegram,
};

/// A copy that stays anyway is the one to keep.
int _compareForKeeping(VideoFacts a, VideoFacts b) {
  final guarded = (a.guards.isEmpty ? 1 : 0) - (b.guards.isEmpty ? 1 : 0);
  return guarded != 0 ? guarded : compareForKeeping(a.item, b.item);
}

int _largestFirst(Finding a, Finding b) {
  final bytes = b.item.bytes.compareTo(a.item.bytes);
  if (bytes != 0) return bytes;
  final age = b.item.addedAt.compareTo(a.item.addedAt);
  return age != 0 ? age : a.item.id.compareTo(b.item.id);
}
