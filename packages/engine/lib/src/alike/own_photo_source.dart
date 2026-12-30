import 'dart:typed_data';
import 'dart:ui' as ui;

import '../guards/safety_facts.dart';
import '../scan/staged_scan.dart';
import 'photo_quality.dart';

/// Opaque RGBA pixels, the right way up.
typedef PhotoPixels = ({Uint8List rgba, int width, int height});

/// What the look at the person's own photos asks the phone. Null when a photo is
/// gone or cannot be opened.
abstract interface class OwnPhotoSource {
  /// The small copy that the phone keeps. It comes fast, but on some phones it
  /// is softer than the photo.
  Future<PhotoPixels?> kept(String id);

  /// From the photo itself.
  Future<PhotoPixels?> fresh(String id);

  Future<ReadWords?> words(String id);

  Future<CloserLook?> lookCloser(String id);
}

/// An [ImageSource] that also gives a preview from the photo itself.
abstract interface class GivesPreviews implements ImageSource {
  Future<PhotoPixels?> preview(String id, int side);

  /// Looks for people on a blurred or dark photo, and rather finds one too many.
  Future<CloserLook?> lookAtPoor(String id);
}

final class PhoneOwnPhotos implements OwnPhotoSource {
  PhoneOwnPhotos(this._images);

  final GivesPreviews _images;

  /// The phone may give a tiny one that the camera has put into the file.
  static const int _leastSide = PhotoQuality.previewSide * 3 ~/ 4;

  @override
  Future<PhotoPixels?> kept(String id) async {
    final small = await _images.thumbnail(id, PhotoQuality.previewSide);
    final pixels = small == null ? null : await _decoded(small);
    if (pixels != null &&
        (pixels.width >= _leastSide || pixels.height >= _leastSide)) {
      return pixels;
    }
    return fresh(id);
  }

  @override
  Future<PhotoPixels?> fresh(String id) =>
      _images.preview(id, PhotoQuality.previewSide);

  @override
  Future<ReadWords?> words(String id) => _images.words(id);

  @override
  Future<CloserLook?> lookCloser(String id) => _images.lookAtPoor(id);

  static Future<PhotoPixels?> _decoded(Uint8List file) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(file);
    ui.ImageDescriptor? image;
    ui.Codec? codec;
    ui.Image? frame;
    try {
      image = await ui.ImageDescriptor.encoded(buffer);
      const side = PhotoQuality.previewSide;
      final isWide = image.width >= image.height;
      final isLarge = image.width > side || image.height > side;
      codec = await image.instantiateCodec(
        targetWidth: isLarge && isWide ? side : null,
        targetHeight: isLarge && !isWide ? side : null,
      );
      frame = (await codec.getNextFrame()).image;
      final bytes = await frame.toByteData();
      if (bytes == null) return null;
      return (
        rgba: Uint8List.sublistView(bytes),
        width: frame.width,
        height: frame.height,
      );
    } on Exception {
      // Not a picture that can be read.
      return null;
    } finally {
      frame?.dispose();
      codec?.dispose();
      image?.dispose();
      buffer.dispose();
    }
  }
}
