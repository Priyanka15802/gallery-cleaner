import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

<<<<<<< HEAD
import 'package:engine/src/bin/phone_bin.dart';
=======
>>>>>>> origin/main
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

<<<<<<< HEAD
import '../bin/fake_bin.dart';
=======
>>>>>>> origin/main
import '../rules/read_rule_book.dart';

const String whatsapp = 'Android/media/com.whatsapp/WhatsApp/Media/';

/// An image in the pretend gallery.
class FakeImage {
  FakeImage({
    this.words = '',
    this.folder = whatsapp,
    this.content,
    this.bytes = 100000,
    this.camera,
    this.pattern = 0,
    this.width = 1000,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime(2026, 6, 10, 8);

  final String folder;

  /// Null when it cannot be opened.
  String? words;
  final String? content;
  final int bytes;
  final String? camera;

  /// Two images look alike when this is equal. Zero is an image of its own.
  final int pattern;
  final int width;
  final DateTime addedAt;
  int changedAt = 1;
  bool isFavourite = false;
}

/// A phone with a gallery in memory and a database on disk. Make a second
/// engine on it to act out closing the app and opening it again.
class FakePhone extends PhoneApi {
  FakePhone(this.images) : folder = Directory.systemTemp.createTempSync('scan');

  /// By id. Higher ids are listed first.
  final Map<int, FakeImage> images;
  final Directory folder;
<<<<<<< HEAD
  late final FakeBin bin = FakeBin(images);
=======
>>>>>>> origin/main
  bool granted = true;

  /// Ids in the order in which they were opened and hashed.
  final List<int> opened = <int>[];
  final List<int> hashed = <int>[];

  /// Runs before an image is opened.
  Future<void> Function(int id)? beforeOpening;

  RealEngine engine() => RealEngine(
    phone: this,
    images: _Opener(this),
<<<<<<< HEAD
    bin: AndroidBin(bin),
=======
>>>>>>> origin/main
    databases: databaseFactoryFfiNoIsolate,
    loadRules: () async => readRuleBook(),
  );

  void throwAway() => folder.deleteSync(recursive: true);

  @override
  Future<String> privateFolder() async => folder.path;

  @override
  Future<PermissionFacts> permissionFacts() async => PermissionFacts(
    all: granted,
    selected: false,
    asked: true,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<List<GalleryRow>> listImages(int? beforeId, int limit) async {
    final ids =
<<<<<<< HEAD
        images.keys
            .where((id) => beforeId == null || id < beforeId)
            .where((id) => !bin.inside.contains(id))
            .toList()
=======
        images.keys.where((id) => beforeId == null || id < beforeId).toList()
>>>>>>> origin/main
          ..sort((a, b) => b.compareTo(a));
    return <GalleryRow>[
      for (final id in ids.take(limit))
        GalleryRow(
          id: id,
          folder: images[id]!.folder,
          name: 'image-$id.jpg',
          bytes: images[id]!.bytes,
          width: images[id]!.width,
          height: images[id]!.width,
          addedAtSeconds: images[id]!.addedAt.millisecondsSinceEpoch ~/ 1000,
          changedAtSeconds: images[id]!.changedAt,
          isFavourite: images[id]!.isFavourite,
        ),
    ];
  }
}

class _Opener implements ImageSource {
  _Opener(this.phone);

  final FakePhone phone;

  @override
  Future<String?> contentKey(String id) async {
    phone.hashed.add(int.parse(id));
    return phone.images[int.parse(id)]?.content ?? 'only $id';
  }

  @override
  Future<SafetyRow?> look(String id) async {
    final number = int.parse(id);
    phone.opened.add(number);
    await phone.beforeOpening?.call(number);
    final image = phone.images[number];
    if (image == null || image.words == null) return null;
    return SafetyRow(
      isFavourite: image.isFavourite,
      cameraMake: image.camera,
      cameraModel: null,
      hasExposure: false,
      faces: <FaceBox>[],
      previewWidth: 64,
      previewHeight: 64,
      previewRgba: _drawing(image.pattern == 0 ? number : image.pattern),
    );
  }

  @override
  Future<String?> words(String id) async => phone.images[int.parse(id)]?.words;
}

/// Coloured squares, different for every [seed]. Smooth, like a drawn card.
Uint8List _drawing(int seed) {
  final random = Random(seed);
  final squares = List<int>.generate(64 * 3, (_) => random.nextInt(256));
  final rgba = Uint8List(64 * 64 * 4);
  for (var i = 0; i < 64 * 64; i++) {
    final square = (i ~/ 64 ~/ 8) * 8 + (i % 64) ~/ 8;
    rgba.setRange(i * 4, i * 4 + 3, squares, square * 3);
    rgba[i * 4 + 3] = 255;
  }
  return rgba;
}
