import 'package:flutter/services.dart';

import 'image_look.dart';
import 'safety_facts.dart';
import 'safety_messages.g.dart';

/// Asks the phone for what the guards need. Android only until A10.
final class SafetyReader {
  SafetyReader([SafetyApi? api]) : _api = api ?? SafetyApi();

  final SafetyApi _api;

  /// ML Kit is sure of faces about 100 pixels wide, a tenth of the image here.
  /// Smaller ones, as in a group, are worth trying.
  static const int _faceSide = 1024;
  static const double _smallestFace = 0.05;

  /// The second look works on a larger picture, because someone far away is
  /// small on it. WhatsApp sends up to 1,600 pixels, and more only in HD.
  static const int _closerSide = 2048;
  static const double _closerSmallestFace = 0.02;

  /// Null when the image is gone, damaged, or could not be looked at. The rules
  /// tick nothing without these facts. The preview in the answer also suits
  /// `ImageFingerprint`.
  Future<SafetyRow?> read(String uri) async {
    try {
      return await _api.inspect(
        uri,
        _faceSide,
        _smallestFace,
        ImageLook.previewSide,
      );
    } on PlatformException catch (error) {
      // Nobody answers at the other end. That is our mistake, not the image's.
      if (error.code == 'channel-error') rethrow;
      return null;
    }
  }

  /// Looks for faces once more, with ML Kit's accurate mode. Null when it could
  /// not be done: that must never pass for "nobody there".
  Future<CloserLook?> lookCloser(String uri) async {
    try {
      final faces = await _api.findFaces(uri, _closerSide, _closerSmallestFace);
      return faces == null ? null : CloserLook(faces: faces);
    } on PlatformException catch (error) {
      if (error.code == 'channel-error') rethrow;
      return null;
    }
  }
}
