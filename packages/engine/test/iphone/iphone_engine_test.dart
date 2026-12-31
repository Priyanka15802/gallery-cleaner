import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/iphone/iphone_bin.dart';
import 'package:engine/src/iphone/iphone_gallery.dart';
import 'package:engine/src/iphone/iphone_images.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_iphone.dart';
import '../scan/fake_phone.dart';

void main() {
  sqfliteFfiInit();
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('iphone'));
  tearDown(() => folder.deleteSync(recursive: true));

  RealEngine engineOn(FakePhotos photos, {FakeIphone? on}) {
    final phone = on ?? FakeIphone(folder: folder.path);
    return RealEngine(
      later: FakeLater(),
      condition: FakeCondition(),
      phone: phone,
      gallery: IphoneGallery(phone, photos),
      images: IphoneImages(photos),
      bin: IphoneBin(photos),
      databases: databaseFactoryFfiNoIsolate,
      loadRules: () async => readRuleBook(),
    );
  }

  Future<Finding?> find(RealEngine engine, String id) async {
    for (final shelf in Shelf.values) {
      for (final finding in await engine.findings(shelf)) {
        if (finding.item.id == id) return finding;
      }
    }
    return null;
  }

  test('no images at all', () async {
    final end = await engineOn(FakePhotos([])).scan().last;
    expect((end.stage, end.total), (ScanStage.done, 0));
  });

  test(
    'a second search asks for a name only where something changed',
    () async {
      final photos = FakePhotos([
        photo('chat', name: 'IMG-20261223-WA0001.jpg', bytes: null),
        photo('edited', bytes: 300),
      ]);
      photos.readings['chat'] = reading('', file: file(5000, 1));
      photos.readings['edited'] = reading('', file: file(300, 2));
      final engine = engineOn(photos);
      await engine.scan().drain<void>();
      expect(photos.named, unorderedEquals(['chat', 'edited']));
      final before = await engine.spaceBySource();

      photos.named.clear();
      photos.opened.clear();
      await engine.scan().drain<void>();
      expect([...photos.named, ...photos.opened], isEmpty);
      final after = await engine.spaceBySource();
      expect(after.keys, {MediaSource.whatsapp, MediaSource.other});
      for (final MapEntry(:key, value: place) in after.entries) {
        expect(
          (place.count, place.bytes),
          (before[key]!.count, before[key]!.bytes),
        );
      }

      photos.photos
        ..removeLast()
        ..add(photo('edited', name: 'IMG-20261224-WA0002.jpg', changed: 200));
      await engine.scan().drain<void>();
      expect(photos.named, ['edited']);
      expect(photos.opened, ['edited']);
      expect((await engine.spaceBySource()).keys, {MediaSource.whatsapp});
    },
  );

  test('a place has no size until all of its images have one', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final photos = FakePhotos([
      photo('a', bytes: null),
      photo('b', bytes: 300),
      photo('c', isScreenshot: true, bytes: 70),
    ]);
    for (final id in ['a', 'b', 'c']) {
      photos.readings[id] = reading('', file: file(5000, id.codeUnitAt(0)));
    }
    final engine = engineOn(photos);
    Future<Map<MediaSource, (int, int)>> space() async => {
      for (final MapEntry(:key, :value)
          in (await engine.spaceBySource()).entries)
        key: (value.count, value.bytes),
    };
    await for (final now in engine.scan()) {
      if (now.stage == ScanStage.copies) break;
    }
    expect(await space(), {
      MediaSource.other: (2, 0),
      MediaSource.screenshot: (1, 70),
    });
    await engine.scan().drain<void>();
    final other = (await space())[MediaSource.other]!;
    expect(other.$1, 2);
    expect(other.$2, greaterThan(5000));
  });

  test('a permission taken away while listing erases nothing', () async {
    final photos = FakePhotos([photo('a')]);
    photos.readings['a'] = reading('Good Morning', file: file(5000, 1));
    final phone = FakeIphone(folder: folder.path);
    final engine = engineOn(photos, on: phone);
    await engine.scan().drain<void>();
    expect(await find(engine, 'a'), isNotNull);

    final before = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = before);
    // The phone then lists nothing, without an error.
    photos.beforeListing = () {
      phone.allowed = false;
      photos.photos.clear();
    };
    expect((await engine.scan().last).stage, ScanStage.failed);
    expect(await find(engine, 'a'), isNotNull);
  });

  test('an older iPhone says sizes only when images are opened', () async {
    final photos = FakePhotos([
      photo('a', bytes: null),
      photo('b', bytes: null, taken: 90),
    ]);
    photos.readings['a'] = reading('Good Morning', file: file(5000, 1));
    photos.readings['b'] = reading('Good Morning', file: file(5000, 1));

    final engine = engineOn(photos);
    final end = await engine.scan().last;
    expect(end.stage, ScanStage.done);
    final found = await find(engine, 'a');
    expect(found?.item.bytes, 5000);
    expect(found?.copyGroup, isNotNull, reason: 'equal files are found');

    // The list still says nothing about sizes. That is not a change.
    photos.opened.clear();
    await engine.scan().drain<void>();
    expect(photos.opened, isEmpty);
    expect((await find(engine, 'a'))?.item.bytes, 5000);
  });

  test('a card in an album that the person made is not ticked', () async {
    // As J020 in the second exam: WhatsApp saved it, the person filed it.
    final albums = <String, List<String>>{
      'WhatsApp': ['a', 'b', 'best'],
      'Family': ['a'],
    };
    final photos = FakePhotos([
      photo('a', bytes: null),
      photo('b', bytes: null),
      photo('best', bytes: null),
    ], albumsByTitle: albums);
    photos.readings['a'] = reading('Good Morning', file: file(5000, 1));
    photos.readings['b'] = reading('Good Night', file: file(6000, 2));
    // These all show the same picture, and the largest is never ticked.
    photos.readings['best'] = reading('Good Day', file: file(9000, 3));
    final engine = engineOn(photos);
    await engine.scan().drain<void>();
    final own = await find(engine, 'a');
    expect(own?.shelf, Shelf.protected);
    expect(own?.guards, [Guard.keptByUser]);
    expect(own?.item.source, MediaSource.whatsapp);
    expect((await find(engine, 'b'))?.tickedInAdvance, isTrue);

    // The next scan sees that the albums changed, and opens nothing again.
    photos.opened.clear();
    albums['Family'] = ['b'];
    await engine.scan().drain<void>();
    expect((await find(engine, 'a'))?.tickedInAdvance, isTrue);
    expect((await find(engine, 'b'))?.guards, [Guard.keptByUser]);
    expect(photos.opened, isEmpty);
  });

  test('people are never ticked, with a face or without', () async {
    const ids = <String>['nobody', 'far face', 'from behind'];
    final photos = FakePhotos(
      [for (final id in ids) photo(id)],
      albumsByTitle: {'WhatsApp': ids},
    );
    for (final (i, id) in ids.indexed) {
      photos.readings[id] = reading(
        'Good Afternoon',
        stripes: i + 1,
        file: file(5000 + i, i),
      );
    }
    final box = FoundBox(left: 0.5, top: 0.5, right: 0.52, bottom: 0.52);
    photos.people['far face'] = FoundPeople(faces: [box], bodies: []);
    photos.people['from behind'] = FoundPeople(faces: [], bodies: [box]);
    final engine = engineOn(photos);
    await engine.scan().drain<void>();
    expect((await find(engine, 'nobody'))!.tickedInAdvance, isTrue);
    for (final id in ids.skip(1)) {
      final found = (await find(engine, id))!;
      expect(found.shelf, Shelf.notSure, reason: id);
      expect(found.tickedInAdvance, isFalse, reason: id);
    }
  });

  test('nobody claims to know the camera of an image in iCloud', () async {
    final photos = FakePhotos([photo('a')]);
    photos.readings['a'] = reading('Good Morning');
    final engine = engineOn(photos);
    await engine.scan().drain<void>();
    final found = await find(engine, 'a');
    expect(found?.shelf, Shelf.goodMorning);
    expect(found?.reasons, isNot(contains(Reason.noCameraDetails)));
  });

  test('writing that was not read, or was guessed at, counts as unread', () {
    final area = FoundBox(left: 0.1, top: 0.4, right: 0.8, bottom: 0.5);
    ReadLine line(double confidence, {double top = 0.4}) => ReadLine(
      text: 'Good morning',
      confidence: confidence,
      box: FoundBox(left: 0.1, top: top, right: 0.8, bottom: top + 0.1),
    );
    OpenedImage open(List<ReadLine> lines) =>
        openedImageFrom(reading('', lines: lines, textAreas: [area]));

    expect(open([line(1)]).hasUnreadWords, isFalse);
    expect(open([line(1)]).text, 'Good morning');
    expect(open([]).hasUnreadWords, isTrue);
    expect(open([line(1, top: 0.8)]).hasUnreadWords, isTrue);
    expect(open([line(0.3)]).hasUnreadWords, isTrue);
    expect(open([line(0.3)]).text, isEmpty);
    expect(open([line(1), line(0.5, top: 0.8)]).hasUnreadWords, isTrue);
    // Vision may have overlooked something.
    expect(openedImageFrom(reading('', textAreas: [])).hasUnreadWords, isTrue);
  });

  test('moves to Recently Deleted, and asks once', () async {
    final photos = FakePhotos([
      for (final id in ['a', 'b', 'c']) photo(id, bytes: null),
    ]);
    for (final (i, id) in ['a', 'b', 'c'].indexed) {
      photos.readings[id] = reading('Good Morning', file: file(1000, i));
    }
    final engine = engineOn(photos);
    await engine.scan().drain<void>();

    photos.saysYes = false;
    final refused = await engine.moveToBin(['a', 'b']);
    expect(refused.cancelledByPerson, isTrue);
    expect((await engine.binState()).count, 0);

    photos.saysYes = true;
    final moved = await engine.moveToBin(['a', 'b', 'unknown']);
    expect(moved.changedIds, unorderedEquals(['a', 'b']));
    expect(moved.failedIds, ['unknown']);
    expect(moved.bytes, 2000);
    expect(photos.questions, 2);

    final state = await engine.binState();
    expect((state.count, state.bytes), (2, 2000));
    expect(state.canRestoreInApp, isFalse);
    expect(state.canEmptyInApp, isFalse);
    expect(await find(engine, 'a'), isNull);
    expect(await find(engine, 'c'), isNotNull);

    // The person brings one back in Photos. It has its old id again.
    photos.photos.add(photo('a', bytes: null));
    expect((await engine.binState()).count, 1);
  });

  group('an own photo', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);
    final today = DateTime(2026, 12, 27);
    final taken = DateTime(2025, 12, 26, 10).millisecondsSinceEpoch ~/ 1000;
    PhotoFile fromCamera(int content) => PhotoFile(
      bytes: 9000,
      contentKey: Uint8List.fromList([content]),
      cameraMake: 'Apple',
      cameraModel: null,
      hasExposure: true,
    );

    test('is found by what the search has seen, never in a chat', () async {
      final photos = FakePhotos(
        [
          photo('still', taken: taken),
          photo('live', taken: taken, hasCameraExtras: true),
          photo('saved', taken: taken),
          photo('chat', taken: taken, hasCameraExtras: true),
          photo('shot', taken: taken, isScreenshot: true),
        ],
        albumsByTitle: {
          'WhatsApp': ['chat'],
        },
      );
      for (final (i, id) in ['still', 'live', 'chat', 'shot'].indexed) {
        photos.readings[id] = reading(
          '',
          file: fromCamera(i),
          lines: [],
          textAreas: [],
        );
      }
      photos.readings['saved'] = reading('', file: file(9000, 9), lines: []);
      final engine = engineOn(photos);
      await engine.scan().drain<void>();
      final first = await engine.ownPhoto(today);
      final second = await engine.ownPhoto(today, without: {first!.id});
      expect({first.id, second?.id}, {'still', 'live'});
      expect(first.source, MediaSource.camera);
      expect(second?.source, MediaSource.camera);
      expect(await engine.ownPhoto(today, without: {'still', 'live'}), isNull);
    });

    test('is not one with writing that nobody could read', () async {
      final photos = FakePhotos([
        photo('a', taken: taken, hasCameraExtras: true),
      ]);
      // Apple sees writing there, and neither reader finds a word.
      photos.readings['a'] = reading('', file: fromCamera(1), lines: []);
      final engine = engineOn(photos);
      await engine.scan().drain<void>();
      expect(await engine.ownPhoto(today), isNull);
    });
  });

  for (final how in <String>['left', 'was edited']) {
    test('no copy stays ticked once the one that stays $how in Photos, and no '
        'name is asked for again', () async {
      final photos = FakePhotos([
        for (final id in ['a', 'b', 'c']) photo(id),
      ]);
      for (final id in ['a', 'b', 'c']) {
        photos.readings[id] = reading('Good Morning', file: file(1000, 1));
      }
      final engine = engineOn(photos);
      await engine.scan().drain<void>();
      Future<List<Finding>> all() =>
          engine.findings(Shelf.goodMorning, limit: 1 << 30);
      final before = await all();
      expect(before, hasLength(3));
      photos.named.clear();
      expect(await all(), hasLength(3));
      expect(photos.named, isEmpty);

      final best = before.singleWhere((f) => f.isBestCopy).item.id;
      if (how == 'left') {
        photos.gone.add(best);
      } else {
        photos.photos[photos.photos.indexWhere((p) => p.id == best)] = photo(
          best,
          changed: 900,
        );
      }
      final now = await all();
      expect(now, hasLength(2));
      expect(now.where((f) => f.isBestCopy), isEmpty);
      // They are only greetings now, and the next search finds them as copies.
      expect(now.every((f) => f.copyGroup == null), isTrue);
    });
  }

  test('an image that may not be deleted has failed', () async {
    final photos = FakePhotos([photo('a'), photo('b')])..locked.add('b');
    final engine = engineOn(photos);
    final moved = await engine.moveToBin(['a', 'b']);
    expect(moved.changedIds, ['a']);
    expect(moved.failedIds, ['b']);
  });
}

PhotoFile file(int bytes, int content) => PhotoFile(
  bytes: bytes,
  contentKey: Uint8List.fromList([content]),
  cameraMake: null,
  cameraModel: null,
  hasExposure: false,
);
