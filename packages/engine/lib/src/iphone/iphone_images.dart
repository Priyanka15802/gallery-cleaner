import 'dart:convert';
import 'dart:typed_data';

import '../guards/image_look.dart';
import '../guards/safety_messages.g.dart';
import '../scan/staged_scan.dart';
import 'iphone_messages.g.dart';

/// Opens images on an iPhone. Apple's Vision reads the words and finds the
/// faces in one go.
final class IphoneImages implements ImageSource {
  IphoneImages(this._photos);

  final IphoneApi _photos;

  /// Large enough for the small print of a bill that fills the image.
  static const int _readingSide = 1600;

  @override
  Future<String?> contentKey(String id) async {
    final key = await _photos.contentKey(id);
    return key == null ? null : base64Encode(key);
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) =>
      _photos.thumbnail(id, size);

  @override
  Future<OpenedImage?> open(String id) async {
    final reading = await _photos.read(id, _readingSide, ImageLook.previewSide);
    return reading == null ? null : openedImageFrom(reading);
  }
}

/// Turns the iPhone's answer into what the scan works with.
OpenedImage openedImageFrom(PhotoReading reading) {
  final file = reading.file;
  return OpenedImage(
    text: reading.lines.map((line) => line.text).join('\n'),
    fileWasRead: file != null,
    bytes: file?.bytes,
    contentKey: file == null ? null : base64Encode(file.contentKey),
    row: SafetyRow(
      isFavourite: reading.isFavourite,
      cameraMake: file?.cameraMake,
      cameraModel: file?.cameraModel,
      hasExposure: file?.hasExposure ?? false,
      faces: <FaceBox>[
        for (final face in reading.faces)
          FaceBox(
            left: face.left,
            top: face.top,
            right: face.right,
            bottom: face.bottom,
          ),
      ],
      previewWidth: reading.previewWidth,
      previewHeight: reading.previewHeight,
      previewRgba: reading.previewRgba,
    ),
  );
}
