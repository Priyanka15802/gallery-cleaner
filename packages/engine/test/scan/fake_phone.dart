import 'dart:io';
import 'dart:math';

import 'package:engine/src/alike/own_photo_source.dart';
import 'package:engine/src/bin/phone_bin.dart';
import 'package:engine/src/gallery/gallery_reader.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/scan/behind_messages.g.dart';
import 'package:engine/src/scan/closed_search.dart';
import 'package:engine/src/scan/condition_messages.g.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:engine/src/videos/phone_videos.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../bin/fake_bin.dart';
import '../reminders/fake_notices.dart';
import '../rules/read_rule_book.dart';
import '../videos/fake_stills.dart';
import '../videos/fake_videos.dart';

const String whatsapp = 'Android/media/com.whatsapp/WhatsApp/Media/';

/// An image in the pretend gallery.
class FakeImage {
  FakeImage({
    this.words = '',
    this.folder = whatsapp,
    this.name,
    this.content,
    this.bytes = 100000,
    this.camera,
    this.pattern = 0,
    this.width = 1000,
    this.isVideo = false,
    this.isPage = false,
    this.faces = const <FaceBox>[],
    this.changedAt = 1,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime(2026, 6, 10, 8);

  String folder;

  /// Null for a name that says nothing.
  final String? name;

  /// Null when it cannot be opened.
  String? words;
  final String? content;
  final int bytes;
  final String? camera;

  /// Two images look alike when this is equal. Zero is an image of its own.
  final int pattern;
  final int width;
  final bool isVideo;

  /// Looks like a sheet with small print, whatever its words say.
  final bool isPage;

  /// Writing that the phone's reader does not know.
  bool hasStrangeWriting = false;

  /// What the first look finds.
  final List<FaceBox> faces;

  /// What the second look finds. Null when it does not work.
  CloserLook? closer = const CloserLook();
  final DateTime addedAt;

  /// In seconds.
  int changedAt;
  bool isFavourite = false;
}

/// A phone with a gallery in memory and a database on disk. Make a second
/// engine on it to act out closing the app and opening it again.
class FakePhone extends PhoneApi {
  FakePhone(this.images) : folder = Directory.systemTemp.createTempSync('scan');

  /// By id. Higher ids are listed first.
  final Map<int, FakeImage> images;
  final Directory folder;
  final FakeNotices notices = FakeNotices();
  late final FakeBin bin = FakeBin(images);
  late final FakeVideos videos = FakeVideos(this);
  late final RealReminders reminders = RealReminders(
    phone: this,
    notices: notices,
  );

  /// Null where nobody looks at what a video shows.
  FakeStills? stills;
  final FakeLater later = FakeLater();
  final FakeCondition condition = FakeCondition();
  final FakeBehind behind = FakeBehind();
  bool granted = true;

  /// The person shares only some photos.
  bool isPartly = false;
  bool asked = true;

  /// So many times the phone lists nothing, although it has images.
  int emptyAnswers = 0;
  final List<Duration> emptyWaits = List<Duration>.filled(3, Duration.zero);

  /// Ids in the order in which they were opened and hashed.
  final List<int> opened = <int>[];
  final List<int> hashed = <int>[];

  /// Those whose words were read.
  final List<int> read = <int>[];

  /// The same, and which part of the image.
  final List<(int, double, double)> parts = <(int, double, double)>[];

  /// Those that got a second look.
  final List<int> closer = <int>[];

  /// Runs before a page is listed, with the id it begins below. Null for the
  /// first page.
  Future<void> Function(int? beforeId)? beforeListing;

  /// How long the phone needs to list one image.
  Duration listingOne = Duration.zero;

  /// How often the models were loaded ahead of a search.
  int warmedUp = 0;

  /// Runs before a file is compared.
  Future<void> Function(int id)? beforeHashing;

  /// Runs before an image is opened.
  Future<void> Function(int id)? beforeOpening;

  /// Runs before the words of an image are read.
  Future<void> Function(int id)? beforeReading;

  /// Runs before an image gets its second look.
  Future<void> Function(int id)? beforeLooking;

  /// How long the engine may look for one own photo.
  Duration ownPhotoWithin = const Duration(seconds: 10);

  /// How the engine counts while it waits for an answer.
  Duration patienceStep = const Duration(seconds: 1);

  /// What the phone's calendar says.
  DateTime today = DateTime(2026, 12, 29, 9);

  RealEngine engine({OwnPhotoSource? ownPhotos}) =>
      _engine(later, ownPhotos: ownPhotos);

  /// The one that the phone starts while the app is closed.
  RealEngine closedEngine() => _engine(NothingLater());

  RealEngine _engine(LaterSearchApi later, {OwnPhotoSource? ownPhotos}) =>
      RealEngine(
        later: later,
        phone: this,
        gallery: GalleryReader(this, emptyWaits: emptyWaits),
        images: _Opener(this),
        bin: AndroidBin(bin),
        videos: AndroidVideos(videos, 2),
        videoStills: stills,
        ownPhotos: ownPhotos,
        databases: databaseFactoryFfiNoIsolate,
        reminders: reminders,
        condition: condition,
        behind: behind,
        askEvery: const Duration(milliseconds: 5),
        ownPhotoWithin: ownPhotoWithin,
        patienceStep: patienceStep,
        loadRules: () async => readRuleBook(),
        now: () => today,
      );

  void throwAway() => folder.deleteSync(recursive: true);

  @override
  Future<String> privateFolder() async => folder.path;

  @override
  Future<PermissionFacts> requestPermission() async {
    asked = granted = true;
    return permissionFacts();
  }

  @override
  Future<PermissionFacts> permissionFacts() async => PermissionFacts(
    all: granted && !isPartly,
    selected: granted && isPartly,
    asked: asked,
    refused: false,
    wouldExplain: false,
  );

  @override
  Future<List<GalleryRow>> listImages(int? beforeId, int limit) async {
    await beforeListing?.call(beforeId);
    if (listingOne > Duration.zero) {
      await Future<void>.delayed(listingOne * limit);
    }
    if (emptyAnswers > 0) {
      emptyAnswers--;
      return <GalleryRow>[];
    }
    final ids =
        images.keys
            .where((id) => beforeId == null || id < beforeId)
            .where((id) => !bin.inside.contains(id) && !images[id]!.isVideo)
            .toList()
          ..sort((a, b) => b.compareTo(a));
    return <GalleryRow>[
      for (final id in ids.take(limit))
        GalleryRow(
          id: id,
          folder: images[id]!.folder,
          name: images[id]!.name ?? 'image-$id.jpg',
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

/// What the app has told the phone about its search.
class FakeLater extends LaterSearchApi {
  final List<SearchState> states = <SearchState>[];
  int turns = 0;

  /// Runs before the app gets its turn.
  Future<void> Function()? beforeTurn;

  @override
  Future<void> takeTurn() async {
    turns++;
    await beforeTurn?.call();
  }

  @override
  Future<void> searchIs(SearchState state) async => states.add(state);
}

/// What the phone would show in the notification behind other apps.
class FakeBehind extends BehindPhoneApi {
  bool isPossible = true;

  /// Stands for a phone that does not answer.
  bool isSilent = false;
  final List<String> words = <String>[];
  final List<({int done, int total, bool isResting})> shown = [];

  @override
  Future<bool> goesOnBehind() async => isPossible;

  @override
  Future<void> nameSearchBehind(
    String channelName,
    String title,
    String stop,
  ) async => words.addAll([channelName, title, stop]);

  @override
  Future<void> searchIsAt(int done, int total, bool isResting) async {
    if (isSilent) throw PlatformException(code: 'channel-error');
    shown.add((done: done, total: total, isResting: isResting));
  }
}

/// Cool and full, until a test says otherwise.
class FakeCondition extends ConditionApi {
  int heat = 0;
  int? battery = 100;
  bool isPluggedIn = false;
  int timesAsked = 0;

  /// Stands for a phone that does not answer.
  bool isSilent = false;

  @override
  Future<ConditionFacts> condition() async {
    timesAsked++;
    if (isSilent) throw PlatformException(code: 'channel-error');
    return ConditionFacts(
      heat: heat,
      batteryPercent: battery,
      isPluggedIn: isPluggedIn,
    );
  }
}

class _Opener implements ImageSource, LoadsModels {
  _Opener(this.phone);

  final FakePhone phone;

  @override
  Future<void> warmUp() async => phone.warmedUp++;

  @override
  Future<String?> contentKey(String id) async {
    phone.hashed.add(int.parse(id));
    await phone.beforeHashing?.call(int.parse(id));
    return phone.images[int.parse(id)]?.content ?? 'only $id';
  }

  @override
  Future<OpenedImage?> open(String id) async {
    final number = int.parse(id);
    phone.opened.add(number);
    await phone.beforeOpening?.call(number);
    final image = phone.images[number];
    if (image == null || image.words == null) return null;
    return OpenedImage(
      row: SafetyRow(
        isFavourite: image.isFavourite,
        cameraMake: image.camera,
        cameraModel: null,
        hasExposure: false,
        faces: image.faces,
        previewWidth: 64,
        previewHeight: 64,
        previewRgba: image.isPage
            ? page()
            : drawing(image.pattern == 0 ? number : image.pattern),
      ),
    );
  }

  @override
  Future<CloserLook?> lookCloser(String id) async {
    await phone.beforeLooking?.call(int.parse(id));
    phone.closer.add(int.parse(id));
    return phone.images[int.parse(id)]?.closer;
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    await phone.beforeReading?.call(int.parse(id));
    if (top == 0) phone.read.add(int.parse(id));
    phone.parts.add((int.parse(id), top, bottom));
    final image = phone.images[int.parse(id)];
    final words = image?.words;
    if (words == null) return null;
    return (
      text: part(words, '\n', top, bottom),
      seesUnread: image!.hasStrangeWriting,
    );
  }
}

/// The lines between [top] and [bottom], as if they stood evenly on the image.
String part(String words, String separator, double top, double bottom) {
  final lines = words.split(separator);
  int at(double place) => (place * lines.length).round();
  return lines.sublist(at(top), at(bottom)).join(separator);
}

/// Coloured squares, different for every [seed]. Smooth, like a drawn card.
Uint8List drawing(int seed) {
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

/// White paper with seven lines of small print.
Uint8List page() {
  final rgba = Uint8List(64 * 64 * 4)..fillRange(0, 64 * 64 * 4, 255);
  for (var y = 8; y < 64; y += 8) {
    for (var x = 8; x < 56; x += 2) {
      rgba.fillRange((y * 64 + x) * 4, (y * 64 + x) * 4 + 3, 0);
    }
  }
  return rgba;
}
