import 'package:pigeon/pigeon.dart';

// What Dart asks of the iPhone's photo library. It is not the Android gallery:
// ids are text, there are albums instead of folders, and an image may be in
// iCloud and not on the phone. Nothing here ever downloads one.
// After a change, run: dart run pigeon --input pigeon/iphone_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/iphone/iphone_messages.g.dart',
    swiftOut: ['ios/engine/Sources/engine/IphoneMessages.g.swift'],
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
/// An album the person or an app made, such as WhatsApp's.
class AlbumRow {
  AlbumRow({required this.id, required this.title});

  final String id;
  final String title;
}

/// One image as the photo library lists it.
class PhotoRow {
  PhotoRow({
    required this.id,
    required this.name,
    required this.bytes,
    required this.width,
    required this.height,
    required this.takenAtSeconds,
    required this.changedAtSeconds,
    required this.isFavourite,
    required this.isScreenshot,
    required this.hasCameraExtras,
    this.isUnchanged = false,
  });

  final String id;
  final String? name;

  /// Null when the phone does not say. It says so from iOS 27 on.
  final int? bytes;
  final int width;
  final int height;

  /// When it was taken, or saved if nobody knows.
  final int takenAtSeconds;

  /// When the picture itself was last edited, or else [takenAtSeconds].
  final int changedAtSeconds;
  final bool isFavourite;
  final bool isScreenshot;

  /// A live photo, a panorama, a portrait with depth or the like. Only a
  /// camera makes these, and they are lost when an image is forwarded.
  final bool hasCameraExtras;

  /// We had it with this time of change, so its name and size were not asked for.
  final bool isUnchanged;
}

/// Something found on an image. Positions go from 0 to 1 across and down.
class FoundBox {
  FoundBox({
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

/// One line that was read. [confidence] runs from 0 to 1.
class ReadLine {
  ReadLine({required this.text, required this.confidence, required this.box});

  final String text;
  final double confidence;
  final FoundBox box;
}

/// What the image shows, in Apple's words, such as `document`.
class ImageLabel {
  ImageLabel({required this.name, required this.confidence});

  final String name;
  final double confidence;
}

/// What the file itself says. Only for a file that is on the phone.
class PhotoFile {
  PhotoFile({
    required this.bytes,
    required this.contentKey,
    required this.cameraMake,
    required this.cameraModel,
    required this.hasExposure,
  });

  final int bytes;

  /// A SHA-256 of the whole file.
  final Uint8List contentKey;
  final String? cameraMake;
  final String? cameraModel;

  /// The file says how long the shutter was open, or how wide.
  final bool hasExposure;
}

/// Everything one look at an image tells.
class PhotoReading {
  PhotoReading({
    required this.isFavourite,
    required this.file,
    required this.faces,
    required this.lines,
    required this.textAreas,
    required this.hindiLines,
    required this.labels,
    required this.previewWidth,
    required this.previewHeight,
    required this.previewRgba,
  });

  final bool isFavourite;

  /// Null when the original is only in iCloud. The rest then comes from the
  /// smaller copy on the phone.
  final PhotoFile? file;
  final List<FoundBox> faces;
  final List<ReadLine> lines;

  /// Where there is writing, also in scripts that cannot be read.
  final List<FoundBox> textAreas;

  /// Every place where our own models see writing, read by one that knows
  /// Devanagari. The text is empty where it knows no letter. Null when the
  /// models could not run.
  final List<ReadLine>? hindiLines;
  final List<ImageLabel> labels;

  /// A small copy without see-through parts, the right way up.
  final int previewWidth;
  final int previewHeight;
  final Uint8List previewRgba;
}

/// Where people are on an image.
class FoundPeople {
  FoundPeople({required this.faces, required this.bodies});

  final List<FoundBox> faces;

  /// Whole people and upper bodies, also from behind.
  final List<FoundBox> bodies;
}

@HostApi()
abstract class IphoneApi {
  @async
  List<AlbumRow> albums();

  /// The newest first. All images when [albumId] is null.
  @async
  List<String> imageIds(String? albumId);

  /// Leaves out those that are gone. In any order. [known] has the time of change
  /// of those we have had before. Asking for the name takes nearly all the time.
  @async
  List<PhotoRow> images(List<String> ids, Map<String, int> known);

  /// A SHA-256 of the whole file. Null when it is not on the phone.
  @async
  Uint8List? contentKey(String id);

  /// Reads the image after reducing its longer side to [side] pixels. The
  /// preview has a longer side of [previewSide]. A smaller image is not
  /// enlarged. Null when the image is gone or damaged.
  @async
  PhotoReading? read(String id, int side, int previewSide);

  /// Looks only for people, after reducing the longer side to [side] pixels: on
  /// the whole image, and when it shows nobody, on parts of it that overlap.
  /// [part] says how much of the longer side each of them shows. On a long,
  /// narrow image it is less, and more pixels are kept. Null when the image is
  /// gone or damaged.
  @async
  FoundPeople? findPeople(String id, int side, double part);

  /// JPEG, or PNG when it is see-through. Null when it cannot be read.
  @async
  Uint8List? thumbnail(String id, int size);

  /// Moves images to Recently Deleted after the phone's own question. Answers
  /// with the ids that were moved, or null when the person said no.
  @async
  List<String>? moveToRecentlyDeleted(List<String> ids);
}
