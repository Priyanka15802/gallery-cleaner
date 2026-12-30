import 'dart:convert';
import 'dart:typed_data';

import '../alike/own_photo_source.dart';
import '../guards/image_look.dart';
import '../guards/safety_facts.dart';
import '../guards/safety_messages.g.dart';
import '../scan/staged_scan.dart';
import 'iphone_messages.g.dart';
import 'iphone_words.dart';

/// Opens images on an iPhone. Apple's Vision reads English and finds the faces,
/// and our own reader adds Hindi, in one go.
final class IphoneImages implements GivesPreviews {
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
  Future<PhotoPixels?> preview(String id, int side) async {
    final reading = await _photos.read(id, _readingSide, side);
    return reading == null
        ? null
        : (
            rgba: reading.previewRgba,
            width: reading.previewWidth,
            height: reading.previewHeight,
          );
  }

  /// The first look works on [_readingSide]. Someone far away is small there.
  static const int _closerSide = 2400;

  /// How much of the longer side each part shows that is searched when the whole
  /// image shows nobody.
  static const double _closerPart = 0.5;

  @override
  Future<CloserLook?> lookCloser(String id) => _look(id, _closerSide);

  /// Made small, a blurred person has edges again.
  @override
  Future<CloserLook?> lookAtPoor(String id) async {
    final small = await _look(id, 400);
    if (small == null || small.showsPerson || small.faces.isNotEmpty) {
      return small;
    }
    return _look(id, _closerSide);
  }

  Future<CloserLook?> _look(String id, int side) async {
    final people = await _photos.findPeople(id, side, _closerPart);
    if (people == null) return null;
    return CloserLook(
      faces: people.faces.map(_faceBox).toList(),
      showsPerson: people.bodies.isNotEmpty,
    );
  }

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    final opened = await open(id);
    final text = opened?.text;
    return text == null
        ? null
        : (text: text, seesUnread: opened!.seesUnreadWriting);
  }
}

/// Turns the iPhone's answer into what the scan works with.
OpenedImage openedImageFrom(PhotoReading reading) {
  final file = reading.file;
  final words = IphoneWords.from(reading);
  return OpenedImage(
    text: words.text,
    hasUnreadWords: words.hasUnread,
    seesUnreadWriting: words.seesUnread,
    fileWasRead: file != null,
    bytes: file?.bytes,
    contentKey: file == null ? null : base64Encode(file.contentKey),
    row: SafetyRow(
      isFavourite: reading.isFavourite,
      cameraMake: file?.cameraMake,
      cameraModel: file?.cameraModel,
      hasExposure: file?.hasExposure ?? false,
      faces: reading.faces.map(_faceBox).toList(),
      previewWidth: reading.previewWidth,
      previewHeight: reading.previewHeight,
      previewRgba: reading.previewRgba,
    ),
  );
}

FaceBox _faceBox(FoundBox face) => FaceBox(
  left: face.left,
  top: face.top,
  right: face.right,
  bottom: face.bottom,
);
