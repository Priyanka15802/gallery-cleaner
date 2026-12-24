import 'dart:io';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/engine.dart';
import 'package:engine/src/iphone/iphone_bin.dart';
import 'package:engine/src/iphone/iphone_gallery.dart';
import 'package:engine/src/iphone/iphone_images.dart';
import 'package:engine/src/iphone/iphone_messages.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_iphone.dart';

void main() {
  sqfliteFfiInit();
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('iphone'));
  tearDown(() => folder.deleteSync(recursive: true));

  RealEngine engineOn(FakePhotos photos) {
    final phone = FakeIphone(folder: folder.path);
    return RealEngine(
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

  test('nobody claims to know the camera of an image in iCloud', () async {
    final photos = FakePhotos([photo('a')]);
    photos.readings['a'] = reading('Good Morning');
    final engine = engineOn(photos);
    await engine.scan().drain<void>();
    final found = await find(engine, 'a');
    expect(found?.shelf, Shelf.goodMorning);
    expect(found?.reasons, isNot(contains(Reason.noCameraDetails)));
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
