import 'package:contracts/contracts.dart';

import 'video_phone.dart';

/// A pretend phone with images from everywhere.
class SpacePhone extends VideoPhone {
  SpacePhone({super.videoState = PhotoAccess.full});

  static const Map<MediaSource, PlaceSummary> places =
      <MediaSource, PlaceSummary>{
        MediaSource.whatsapp: PlaceSummary(count: 26900, bytes: 3800000000),
        MediaSource.whatsappBusiness: PlaceSummary(count: 200, bytes: 90000000),
        MediaSource.telegram: PlaceSummary(count: 34, bytes: 10000000),
        MediaSource.screenshot: PlaceSummary(count: 640, bytes: 210000000),
        MediaSource.download: PlaceSummary(count: 1, bytes: 400000),
        MediaSource.camera: PlaceSummary(count: 1706, bytes: 4100000000),
        MediaSource.instagram: PlaceSummary(count: 12, bytes: 5000000),
        MediaSource.other: PlaceSummary(count: 300, bytes: 95000000),
      };

  @override
  Future<Map<MediaSource, PlaceSummary>> spaceBySource() async => places;
}
