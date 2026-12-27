import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';

/// How many images came from one place, and how large they are. No size when
/// the engine does not know it.
typedef Place = ({int count, int? bytes});

const Set<MediaSource> chatPlaces = <MediaSource>{
  MediaSource.whatsapp,
  MediaSource.whatsappBusiness,
  MediaSource.telegram,
};

/// Where the listed images came from. Null with an engine that cannot say.
Future<Map<MediaSource, Place>?> readPlaces(EngineApi engine) async {
  if (engine case final SpaceApi space) {
    return <MediaSource, Place>{
      for (final MapEntry(:key, :value)
          in (await space.spaceBySource()).entries)
        // Images without any bytes: an iPhone before iOS 27 does not know the
        // size of all of them.
        key: (
          count: value.count,
          bytes: value.bytes == 0 && value.count > 0 ? null : value.bytes,
        ),
    };
  }
  if (engine case final OverviewApi overview) {
    return <MediaSource, Place>{
      for (final MapEntry(:key, :value)
          in (await overview.imagesBySource()).entries)
        key: (count: value, bytes: null),
    };
  }
  return null;
}

/// All of them together, without a size when one of them has none.
Place addUp(Iterable<Place> places) => places.fold(
  (count: 0, bytes: 0),
  (sum, place) => (
    count: sum.count + place.count,
    bytes: switch ((sum.bytes, place.bytes)) {
      (final int a, final int b) => a + b,
      _ => null,
    },
  ),
);

/// What came from chats. Null when nothing did, and on an iPhone, which does
/// not tell where most images came from, so that the number would be too small.
Place? fromChats(Map<MediaSource, Place> places) {
  if (defaultTargetPlatform == TargetPlatform.iOS) return null;
  final chats = addUp(<Place>[
    for (final source in chatPlaces) ?places[source],
  ]);
  return chats.count == 0 ? null : chats;
}

/// Whether the app may see every video. This never asks. Of only some videos,
/// the number says nothing about the phone.
Future<bool> maySeeVideos(EngineApi engine) async =>
    engine is VideoApi &&
    await (engine as VideoApi).videoAccess() == PhotoAccess.full;

/// The videos that came from chats. Null when they cannot be listed.
Future<Place?> readChatVideos(EngineApi engine) async {
  if (engine is! VideoApi) return null;
  final videos = engine as VideoApi;
  // Only the list matters here, not which ones are copies.
  await for (final now in videos.scanVideos()) {
    if (now.stage == ScanStage.failed) return null;
    if (now.stage != ScanStage.listing) break;
  }
  const page = 500;
  var count = 0;
  var bytes = 0;
  for (var offset = 0; ; offset += page) {
    final found = await videos.videos(offset: offset, limit: page);
    for (final Finding(:item) in found) {
      if (!chatPlaces.contains(item.source)) continue;
      count++;
      bytes += item.bytes;
    }
    if (found.length < page) return (count: count, bytes: bytes);
  }
}
