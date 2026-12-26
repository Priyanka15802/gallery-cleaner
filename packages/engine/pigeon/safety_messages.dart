import 'package:pigeon/pigeon.dart';

// How Dart asks the phone for what the guards need to know about an image.
// Android only: the iPhone answers through iphone_messages.dart.
// After a change, run: dart run pigeon --input pigeon/safety_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/guards/safety_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/SafetyMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
  ),
)
/// Where a face is. Positions go from 0 to 1 across and down the image.
class FaceBox {
  FaceBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;
}

class SafetyRow {
  SafetyRow({
    required this.isFavourite,
    required this.cameraMake,
    required this.cameraModel,
    required this.hasExposure,
    required this.faces,
    required this.previewWidth,
    required this.previewHeight,
    required this.previewRgba,
  });

  final bool isFavourite;

  /// Written in the file by the camera. Null when they are not there.
  final String? cameraMake;
  final String? cameraModel;

  /// The file says how long the shutter was open, or how wide.
  final bool hasExposure;
  final List<FaceBox> faces;

  /// A small copy without see-through parts, the right way up.
  final int previewWidth;
  final int previewHeight;
  final Uint8List previewRgba;
}

/// What the second look for people found.
class PeopleRow {
  PeopleRow({
    required this.faces,
    required this.person,
    required this.personInPart,
  });

  final List<FaceBox> faces;

  /// How sure the model is that somebody is there, from 0 to 1. It also knows
  /// people from behind and from far away.
  final double person;

  /// The same for the part of the image where it is surest. Zero when there was
  /// no need to look at the parts.
  final double personInPart;
}

@HostApi()
abstract class SafetyApi {
  /// Looks at the image at [uri], a `content://` or `file://` address. Faces
  /// are looked for after reducing its longer side to [faceSide] pixels, and
  /// only if they are at least [smallestFace] of the image's width. The preview
  /// has a longer side of [previewSide]. A smaller image is not enlarged.
  ///
  /// Null when the image is gone or damaged.
  @asyncCallback
  SafetyRow? inspect(
    String uri,
    int faceSide,
    double smallestFace,
    int previewSide,
  );

  /// Looks only for people: for faces with the slower, more accurate mode, and
  /// for whole people. The longer side is reduced to [side] pixels first. Faces
  /// and people are looked for on the whole image, and when it shows no face, on
  /// parts of it that overlap. [smallestFace] is a share of the longer side of
  /// each, and [facePart] and [personPart] say how much of the image's longer
  /// side a part shows. On a long, narrow image it is less. There [side] is
  /// what the longer side of a wide photo would get, so that it stays sharp.
  ///
  /// Null when the image is gone or damaged.
  @asyncCallback
  PeopleRow? findPeople(
    String uri,
    int side,
    double smallestFace,
    double facePart,
    double personPart,
  );
}
