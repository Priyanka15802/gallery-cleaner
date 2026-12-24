import 'package:flutter/services.dart';

import 'image_look.dart';
import 'safety_messages.g.dart';

/// Asks the phone for what the guards need. Android only until A10.
final class SafetyReader {
  SafetyReader([SafetyApi? api]) : _api = api ?? SafetyApi();

  final SafetyApi _api;

  /// ML Kit is sure of faces about 100 pixels wide, a tenth of the image here.
  /// Smaller ones, as in a group, are worth trying.
  static const int _faceSide = 1024;
  static const double _smallestFace = 0.05;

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
}
