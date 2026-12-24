import 'package:pigeon/pigeon.dart';

// How Dart asks Android about videos.
// After a change, run: dart run pigeon --input pigeon/video_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/videos/video_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/VideoMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
  ),
)
/// The same facts as `PermissionFacts` in `messages.dart`, about videos.
class VideoPermissionFacts {
  VideoPermissionFacts({
    required this.all,
    required this.selected,
    required this.asked,
    required this.refused,
    required this.wouldExplain,
  });

  final bool all;
  final bool selected;
  final bool asked;
  final bool refused;
  final bool? wouldExplain;
}

/// The same as `GalleryRow` in `messages.dart`, for a video.
class VideoRow {
  VideoRow({
    required this.id,
    required this.folder,
    required this.name,
    required this.bytes,
    required this.width,
    required this.height,
    required this.addedAtSeconds,
    required this.changedAtSeconds,
    required this.isFavourite,
  });

  final int id;
  final String folder;
  final String name;
  final int bytes;
  final int width;
  final int height;
  final int addedAtSeconds;
  final int changedAtSeconds;
  final bool isFavourite;
}

@HostApi()
abstract class VideoPhoneApi {
  VideoPermissionFacts permissionFacts();

  /// Shows the system's question if it still can, then says how things stand.
  @async
  VideoPermissionFacts requestPermission();

  /// Up to [limit] videos with an id below [beforeId], highest id first.
  @async
  List<VideoRow> list(int? beforeId, int limit);

  /// A SHA-256 of the whole file. Null when it cannot be read.
  @async
  Uint8List? contentKey(int id);

  /// A still from the video. Null when there is none.
  @async
  Uint8List? thumbnail(int id, int size);
}
