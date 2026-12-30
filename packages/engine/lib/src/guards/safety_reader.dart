import 'package:flutter/services.dart';

import 'image_look.dart';
import 'safety_facts.dart';
import 'safety_messages.g.dart';

/// Asks the phone for what the guards need. Android only until A10.
final class SafetyReader {
  SafetyReader([SafetyApi? api]) : _api = api ?? SafetyApi();

  final SafetyApi _api;

  /// Among 87 photos of people the quick search found somebody on 77, no matter
  /// whether they had 1,024, 640 or 512 pixels, and took 170, 90 and 61 ms on an
  /// emulator. With 384 it found somebody on 66. What it misses, the second look
  /// is there for.
  static const int _faceSide = 512;
  static const double _smallestFace = 0.05;

  /// The second look works on a larger picture, because someone far away is
  /// small on it. WhatsApp sends up to 1,600 pixels, and more only in HD.
  static const int _closerSide = 1600;

  /// Of the whole image, and of each part. Below a tenth ML Kit's accurate mode
  /// takes over 100 MB of memory, so smaller parts have to find small faces.
  static const double _closerSmallestFace = 0.1;

  /// With a smallest face of a tenth, the parts show heads from 5 in 100 of the
  /// longer side on, as the quick look does.
  static const double _facePart = 0.5;

  /// The model sees smaller people than that, so larger and fewer parts do.
  static const double _personPart = 0.6;

  /// Most photos of people get more than 0.5 and most others less than 0.1.
  /// Lower it to miss fewer people and lose more ticks.
  static const double _surelySomebody = 0.25;

  /// On a part without people the model is less sure of itself. Of 278 photos
  /// of people with small heads the whole image alone misses 17, with the parts
  /// 4. Of 443 drawn cards this takes the tick from one, and 0.25 from 11.
  static const double _somebodyInPart = 0.4;

  /// On a blurred or dark photo both looks are less sure. Nothing is lost there
  /// but the tick that comes with a whole year, so less is enough (B78). Of 180
  /// free photos of people, made blurred, this misses 9 and the limits above 33.
  /// It takes 120 of 180 others for people as well, and half of these limits
  /// would take 155.
  static const double _perhapsSomebody = 0.1;
  static const double _perhapsInPart = 0.2;

  /// Made small, a blurred face has edges again.
  static const int _poorSide = 400;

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

  /// Only the preview, with a longer side of [side]. The quick search for faces
  /// comes with it.
  Future<SafetyRow?> readPreview(String uri, int side) async {
    try {
      return await _api.inspect(uri, side, _smallestFace, side);
    } on PlatformException catch (error) {
      if (error.code == 'channel-error') rethrow;
      return null;
    }
  }

  /// Loads the models for both looks, with one picture and nothing else to look
  /// at. The first image of a search then need not wait for them.
  Future<void> warmUp(String uri) => Future.wait(<Future<void>>[
    _api.inspect(uri, _faceSide, _smallestFace, ImageLook.previewSide),
    // The whole picture only: its parts would load nothing more.
    _api.findPeople(uri, _closerSide, _closerSmallestFace, 1, 1),
  ]);

  /// Looks for people once more: for faces with ML Kit's accurate mode, and for
  /// whole people with a model of its own. Null when it could
  /// not be done: that must never pass for "nobody there".
  Future<CloserLook?> lookCloser(String uri) => _look(
    uri,
    side: _closerSide,
    somebody: _surelySomebody,
    inPart: _somebodyInPart,
  );

  /// The same for a blurred or dark photo. It rather finds one too many.
  Future<CloserLook?> lookAtPoor(String uri) async {
    for (final side in <int>[_poorSide, _closerSide]) {
      final look = await _look(
        uri,
        side: side,
        somebody: _perhapsSomebody,
        inPart: _perhapsInPart,
      );
      if (look == null || look.showsPerson || look.faces.isNotEmpty) {
        return look;
      }
    }
    return const CloserLook();
  }

  Future<CloserLook?> _look(
    String uri, {
    required int side,
    required double somebody,
    required double inPart,
  }) async {
    try {
      final people = await _api.findPeople(
        uri,
        side,
        _closerSmallestFace,
        _facePart,
        _personPart,
      );
      if (people == null) return null;
      return CloserLook(
        faces: people.faces,
        showsPerson: people.person >= somebody || people.personInPart >= inPart,
      );
    } on PlatformException catch (error) {
      if (error.code == 'channel-error') rethrow;
      return null;
    }
  }
}
