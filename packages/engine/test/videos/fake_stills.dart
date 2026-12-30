import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter/foundation.dart';

import '../scan/fake_phone.dart';

/// What a video shows from [from] on, which runs from 0 to 1.
class Scene {
  const Scene(
    this.words, {
    this.from = 0,
    this.isPhoto = false,
    this.isBlank = false,
    this.hasPhoto = false,
    this.faces = const <FaceBox>[],
    this.closer = const CloserLook(),
  });

  final String words;
  final double from;

  /// With grain everywhere, as a camera makes it.
  final bool isPhoto;

  /// One colour and nothing else.
  final bool isBlank;

  /// A small photo stands on the drawing.
  final bool hasPhoto;
  final List<FaceBox> faces;

  /// Null when the second look does not work.
  final CloserLook? closer;
}

/// The still pictures of pretend videos.
class FakeStills implements ImageSource {
  FakeStills(this.scenes);

  /// By the video's id. One that is not here cannot be opened.
  final Map<int, List<Scene>> scenes;

  /// Those without a preview of the phone.
  final Set<int> withoutPreview = <int>{};

  /// Every still that was opened, such as `7#still=0.5`.
  final List<String> opened = <String>[];

  /// Runs before a still is opened.
  Future<void> Function(int id)? beforeOpening;

  /// The videos of which something was opened, each once.
  List<int> get videos =>
      <int>{for (final id in opened) int.parse(id.split('#').first)}.toList();

  Scene? _at(String id) {
    final [video, place] = id.split('#still=');
    final scenes = this.scenes[int.parse(video)];
    if (scenes == null) return null;
    if (place == 'preview') {
      return withoutPreview.contains(int.parse(video)) ? null : scenes.first;
    }
    return scenes.lastWhere((scene) => scene.from <= double.parse(place));
  }

  @override
  Future<OpenedImage?> open(String id) async {
    opened.add(id);
    await beforeOpening?.call(int.parse(id.split('#').first));
    final scene = _at(id);
    if (scene == null) return null;
    return OpenedImage(
      row: SafetyRow(
        isFavourite: false,
        hasExposure: false,
        faces: scene.faces,
        previewWidth: 64,
        previewHeight: 64,
        previewRgba: scene.isPhoto
            ? _grain()
            : scene.isBlank
            ? (Uint8List(64 * 64 * 4)..fillRange(0, 64 * 64 * 4, 255))
            : _drawingWith(scene.hasPhoto ? _grain() : null, id.hashCode),
      ),
    );
  }

  @override
  Future<CloserLook?> lookCloser(String id) async => _at(id)?.closer;

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    final scene = _at(id);
    return scene == null ? null : (text: scene.words, seesUnread: false);
  }

  @override
  Future<String?> contentKey(String id) => throw UnimplementedError();

  @override
  Future<Uint8List?> thumbnail(String id, int size) =>
      throw UnimplementedError();
}

/// A drawing with a square of [photo] in the middle.
Uint8List _drawingWith(Uint8List? photo, int seed) {
  final rgba = drawing(seed);
  if (photo == null) return rgba;
  for (var y = 16; y < 48; y++) {
    rgba.setRange(
      (y * 64 + 16) * 4,
      (y * 64 + 48) * 4,
      photo,
      (y * 64 + 16) * 4,
    );
  }
  return rgba;
}

Uint8List _grain() => Uint8List.fromList(<int>[
  for (var i = 0; i < 64 * 64; i++)
    for (var part = 0; part < 4; part++) part == 3 ? 255 : (i * 7919) % 251,
]);
