import 'package:pigeon/pigeon.dart';

// What Dart may ask of the phone. Keep it thin: no decisions on the other side.
// After a change, run: dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/app/shuddhify/engine/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'app.shuddhify.engine'),
    swiftOut: ['ios/engine/Sources/engine/Messages.g.swift'],
  ),
)
/// The phone the engine runs on. Shown in the lab app next to timings.
class DeviceInfo {
  DeviceInfo({required this.model, required this.systemVersion});

  final String model;

  /// For example `Android 16 (API 36)` or `iOS 26.1`.
  final String systemVersion;
}

/// What the phone says about photo permission. Dart turns it into an answer.
class PermissionFacts {
  PermissionFacts({
    required this.all,
    required this.selected,
    required this.asked,
    required this.refused,
    required this.wouldExplain,
  });

  /// The app may read every photo.
  final bool all;

  /// The app may read the photos the person picked.
  final bool selected;

  /// The system's question has been answered or closed at least once.
  final bool asked;

  /// The person has said no since the app last had access.
  final bool refused;

  /// The system will ask again after a refusal. Null when no screen is open,
  /// because only a screen can find out.
  final bool? wouldExplain;
}

/// One image as the gallery lists it.
class GalleryRow {
  GalleryRow({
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

  /// Relative to the storage it is on, for example `DCIM/Camera/`.
  final String folder;
  final String name;

  /// Zero, like the width and height, when the gallery does not know.
  final int bytes;
  final int width;
  final int height;
  final int addedAtSeconds;

  /// When the file itself last changed.
  final int changedAtSeconds;
  final bool isFavourite;
}

@HostApi()
abstract class PhoneApi {
  DeviceInfo deviceInfo();

  /// Opens this app's page in the system settings.
  void openSystemSettings();

  PermissionFacts permissionFacts();

  /// Shows the system's question if it still can, then says how things stand.
  @async
  PermissionFacts requestPermission();

  /// Up to [limit] images with an id below [beforeId], highest id first.
  /// Ids only go up, so images that arrive or leave meanwhile shift nothing.
  @async
  List<GalleryRow> listImages(int? beforeId, int limit);

  /// A SHA-256 of the whole file, the same only for equal files. Null when it
  /// cannot be read.
  @async
  Uint8List? contentKey(int id);

  /// A folder of this app's own that the phone leaves out of its backups.
  String privateFolder();

  /// JPEG, or PNG when it is see-through. Null when it cannot be read.
  @async
  Uint8List? thumbnail(int id, int size);
}
