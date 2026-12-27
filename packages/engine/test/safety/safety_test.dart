// Ways in which an image could be lost by mistake. The first of each kind is
// from Track C (C10) and failed before the way was closed.
// See docs/input/safety.md.

import 'dart:math';
import 'dart:typed_data';

import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/bin_messages.g.dart';
import 'package:engine/src/bin/phone_bin.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:engine/src/videos/phone_videos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../bin/fake_bin.dart';
import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  RealEngine engineOn(FakePhone phone, {PhoneBin? bin, ImageSource? images}) =>
      RealEngine(
        later: FakeLater(),
        condition: FakeCondition(),
        phone: phone,
        images: images ?? _Opener(phone),
        bin: bin ?? AndroidBin(phone.bin),
        videos: AndroidVideos(phone.videos, 2),
        databases: databaseFactoryFfiNoIsolate,
        reminders: RealReminders(phone: phone, notices: phone.notices),
        loadRules: () async => readRuleBook(),
      );

  Future<Finding?> findingOf(RealEngine engine, String id) async {
    for (final shelf in Shelf.values) {
      for (final finding in await engine.findings(shelf, limit: 10000)) {
        if (finding.item.id == id) return finding;
      }
    }
    return null;
  }

  // Finding 1 in safety.md.
  test(
    'an image the person brought back is not ticked for them again',
    () async {
      final phone = phoneWith({
        for (var id = 1; id <= 3; id++)
          id: FakeImage(words: morning, bytes: 1000 + id),
      });
      final engine = engineOn(phone);
      await engine.scan().drain<void>();
      expect(
        (await findingOf(engine, '1'))!.tickedInAdvance,
        isTrue,
        reason: 'the test needs a greeting that is ticked in advance',
      );

      await engine.moveToBin(['1']);
      // The person opens Bin, picks this one image and brings it back.
      expect((await engine.restoreFromBin(['1'])).changedIds, ['1']);
      await engine.scan().drain<void>();

      final back = await findingOf(engine, '1');
      expect(back, isNotNull);
      expect(
        back!.tickedInAdvance,
        isFalse,
        reason:
            'the person said they want this image; the next Move on its '
            'shelf would put it in the bin again without a tap',
      );
    },
  );

  test('nor when another app brought it back, and the counts agree', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(words: morning, bytes: 1000 + id),
    });
    final engine = engineOn(phone);
    await engine.scan().drain<void>();
    await engine.moveToBin(['1', '2']);
    phone.bin.inside.remove(1);
    expect((await engine.binState()).count, 1);

    Future<void> check(RealEngine engine) async {
      final shelf = (await engine.shelves()).single;
      expect((shelf.shelf, shelf.count), (Shelf.goodMorning, 2));
      expect((shelf.tickedCount, shelf.tickedBytes), (1, 1003));
      expect((await findingOf(engine, '1'))!.tickedInAdvance, isFalse);
      expect((await findingOf(engine, '1'))!.guards, isEmpty);
      expect((await findingOf(engine, '3'))!.tickedInAdvance, isTrue);
    }

    await check(engine);
    expect((await engine.scan().last).foundCount, 1);
    // The app was closed and opened again.
    await check(engineOn(phone));
  });

  test('an image the person did not move after all stays ticked', () async {
    final phone = phoneWith({1: FakeImage(words: morning)});
    final engine = engineOn(phone);
    await engine.scan().drain<void>();
    phone.bin.answers.addAll([BinAnswer.no, BinAnswer.noAnswer]);
    await engine.moveToBin(['1']);
    await engine.moveToBin(['1']);
    expect((await engine.binState()).count, 0);
    expect((await findingOf(engine, '1'))!.tickedInAdvance, isTrue);
  });

  // Finding 3 in safety.md.
  test('emptying never deletes an image that was brought back meanwhile', () async {
    const count = 2500;
    final phone = phoneWith({
      for (var id = 1; id <= count; id++)
        id: FakeImage(words: morning, bytes: 1000 + id),
    });
    final bin = _PersonRestoresDuringFirstQuestion(phone.images);
    final engine = engineOn(phone, bin: AndroidBin(bin));
    final ids = <String>[for (var id = 1; id <= count; id++) '$id'];
    expect((await engine.moveToBin(ids)).changedIds, hasLength(count));

    // More than 2000, so two questions. While the phone shows the first one,
    // the person brings one image of the second batch back in the Gallery app.
    final emptied = await engine.emptyBin();

    final restored = bin.restored;
    expect(restored, isNotNull);
    expect(
      phone.images.containsKey(restored),
      isTrue,
      reason:
          'image $restored was back in the gallery when the second '
          'question was asked, and was deleted for good',
    );
    expect(emptied.changedIds, hasLength(count - 1));
    expect(emptied.failedIds, isEmpty, reason: 'nobody wants it deleted');
    expect(phone.images, hasLength(1));
  });

  // Finding 4 in safety.md.
  test('a copy is not ticked while its best copy is in the bin, also when the '
      'best copy was moved during a scan', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 3; id++)
        id: FakeImage(content: 'same', bytes: 5000, words: 'Tea at four'),
    });
    final opener = _Opener(phone);
    final engine = engineOn(phone, images: opener);
    await engine.scan().drain<void>();
    final best = (await engine.findings(Shelf.copies))
        .singleWhere((f) => f.isBestCopy)
        .item
        .id;

    // A new image of the same size arrives, so the next scan compares copies
    // again. While it
    // does, the person ticks the copy that stays by hand and moves it.
    phone.images[4] = FakeImage(
      words: 'Meeting notes',
      bytes: 5000,
      content: 'other',
    );
    opener.whileHashing = (id) async {
      if (id != 4) return;
      opener.whileHashing = null;
      expect((await engine.moveToBin([best])).changedIds, [best]);
    };
    List<Finding>? seen;
    // The person opens the copies shelf while the new image is being read.
    phone.beforeOpening = (id) async {
      if (id != 4) return;
      phone.beforeOpening = null;
      seen = await engine.findings(Shelf.copies);
    };
    await engine.scan().drain<void>();

    expect(seen, isNotNull);
    expect(seen!.map((f) => f.item.id), isNot(contains(best)));
    expect(
      seen!.where((f) => f.tickedInAdvance),
      isEmpty,
      reason: 'the one that stays is in the bin',
    );
    // The next scan chooses another one to stay.
    await engine.scan().drain<void>();
    final left = await engine.findings(Shelf.copies);
    expect(left, hasLength(2));
    expect(left.where((f) => f.isBestCopy), hasLength(1));
    expect(left.where((f) => f.tickedInAdvance), hasLength(1));
  });
}

/// Records each question, and acts out a person who brings one image back in
/// another app while the phone's first question is open.
class _PersonRestoresDuringFirstQuestion extends FakeBin {
  _PersonRestoresDuringFirstQuestion(super.images);

  int? restored;

  @override
  Future<BinAnswer> deleteForGood(List<int> ids) async {
    if (restored == null) {
      final asked = ids.toSet();
      restored = inside.firstWhere((id) => !asked.contains(id));
      inside.remove(restored);
    }
    return super.deleteForGood(ids);
  }
}

/// Like the opener of FakePhone, with a hook while a content key is made.
class _Opener implements ImageSource {
  _Opener(this.phone);

  final FakePhone phone;
  Future<void> Function(int id)? whileHashing;

  @override
  Future<String?> contentKey(String id) async {
    final number = int.parse(id);
    await whileHashing?.call(number);
    return phone.images[number]?.content ?? 'only $id';
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;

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
        faces: <FaceBox>[],
        previewWidth: 64,
        previewHeight: 64,
        previewRgba: _drawing(image.pattern == 0 ? number : image.pattern),
      ),
    );
  }

  @override
  Future<CloserLook?> lookCloser(String id) async => const CloserLook();

  @override
  Future<ReadWords?> words(
    String id, {
    double top = 0,
    double bottom = 1,
  }) async {
    final words = phone.images[int.parse(id)]?.words;
    return words == null ? null : (text: words, seesUnread: false);
  }
}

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
