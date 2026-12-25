import 'dart:convert';
import 'dart:math';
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

  @override
  Future<String?> words(String id) async => (await open(id))?.text;
}

/// Vision answers with 0.3, 0.5 or 1. Hindi comes out as Latin letters that
/// mean nothing, mostly with 0.3.
const double _surelyRead = 0.5;

/// Whether at least half of [area] lies in [line].
bool _coversHalf(FoundBox line, FoundBox area) {
  final width = min(line.right, area.right) - max(line.left, area.left);
  final height = min(line.bottom, area.bottom) - max(line.top, area.top);
  if (width <= 0 || height <= 0) return false;
  final whole = (area.right - area.left) * (area.bottom - area.top);
  return width * height * 2 >= whole;
}

/// Turns the iPhone's answer into what the scan works with.
OpenedImage openedImageFrom(PhotoReading reading) {
  final file = reading.file;
  final read = reading.lines.where((line) => line.confidence >= _surelyRead);
  return OpenedImage(
    text: read.map((line) => line.text).join('\n'),
    hasUnreadWords: reading.textAreas.any(
      (area) => !read.any((line) => _coversHalf(line.box, area)),
    ),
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
