import 'dart:async';
import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/staged_scan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';
const String bill = 'Electricity Bill\nAmount due Rs 1,240\nBill No 88213';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  FakePhone greetings(int count) => phoneWith({
    for (var id = 1; id <= count; id++)
      id: FakeImage(
        words: morning,
        bytes: 1000 + id,
        addedAt: DateTime(2026, 6, 10, 8, id),
      ),
  });

  Future<Map<String, Finding>> found(RealEngine engine) async => {
    for (final shelf in Shelf.values)
      for (final finding in await engine.findings(shelf, limit: 10000))
        finding.item.id: finding,
  };

  test('goes through the stages and fills the shelves', () async {
    final phone = phoneWith({
      1: FakeImage(words: morning, bytes: 1000),
      2: FakeImage(words: bill, bytes: 2000),
      3: FakeImage(folder: 'DCIM/Camera/', bytes: 9000),
      4: FakeImage(bytes: 4000),
      5: FakeImage(
        words: 'Happy Diwali',
        bytes: 5000,
        addedAt: DateTime(2026, 11, 8),
      ),
    });
    final engine = phone.engine();
    final progress = await engine.scan().toList();
    final stages = <ScanStage>[];
    for (final p in progress) {
      if (stages.isEmpty || stages.last != p.stage) stages.add(p.stage);
    }
    expect(stages, [
      ScanStage.listing,
      ScanStage.copies,
      ScanStage.reading,
      ScanStage.done,
    ]);
    expect(progress.last.done, 5);
    expect(progress.last.total, 5);
    expect(progress.last.foundCount, 2);
    expect(progress.last.foundBytes, 6000);

    final shelves = await engine.shelves();
    expect(
      [for (final s in shelves) '${s.shelf.name} ${s.count} ${s.bytes}'],
      ['protected 2 11000', 'festivals 1 5000', 'goodMorning 1 1000'],
    );
    expect(shelves.last.tickedCount, 1);
    expect(shelves.last.tickedBytes, 1000);
    expect(shelves.last.coverIds, ['1']);
    final festival = (await engine.festivals()).single;
    expect(festival.key, 'diwali-2026');
    expect(
      (await engine.findings(
        Shelf.festivals,
        festivalKey: 'diwali-2026',
      )).single.item.id,
      '5',
    );
    expect(
      await engine.findings(Shelf.festivals, festivalKey: 'holi-2026'),
      isEmpty,
    );
    expect(phone.opened, isNot(contains(3)), reason: 'a camera photo is safe');
  });

  test('words that cannot change the answer are not read', () async {
    final phone = phoneWith({
      1: FakeImage(words: morning, bytes: 1000, camera: 'Some camera'),
      2: FakeImage(words: morning, bytes: 2000),
    });
    final engine = phone.engine();
    expect((await engine.scan().last).done, 2);
    expect(phone.read, [2]);
    final now = await found(engine);
    expect(now['1']!.guards, [Guard.takenWithCamera]);
    expect(now['2']!.tickedInAdvance, isTrue);
  });

  test('without permission it fails and opens nothing', () async {
    final phone = greetings(3)..granted = false;
    final progress = await phone.engine().scan().toList();
    expect(progress.single.stage, ScanStage.failed);
    expect(phone.opened, isEmpty);
  });

  test('the first image is on its shelf before the second is done', () async {
    final phone = greetings(20);
    final slow = Completer<void>();
    phone.beforeOpening = (id) => id == 20 ? Future.value() : slow.future;
    final engine = phone.engine();
    final first = await engine.scan().firstWhere((p) {
      if (p.foundCount > 0 && !slow.isCompleted) slow.complete();
      return p.foundCount > 0;
    });
    expect(first.foundCount, 1);
  });

  test('chat images first, the newest first', () async {
    final phone = phoneWith({
      1: FakeImage(folder: 'Pictures/', addedAt: DateTime(2026, 12, 9)),
      2: FakeImage(folder: 'Telegram/', addedAt: DateTime(2026, 12, 8)),
      3: FakeImage(addedAt: DateTime(2026, 12, 1)),
      4: FakeImage(addedAt: DateTime(2026, 12, 9)),
      5: FakeImage(
        folder: 'Android/media/com.whatsapp.w4b/',
        addedAt: DateTime(2026, 12, 2),
      ),
    });
    await phone.engine().scan().drain<void>();
    expect(phone.opened, [4, 2, 5, 3, 1]);
  });

  test('images from mornings and festivals come before newer ones', () async {
    final phone = phoneWith({
      1: FakeImage(addedAt: DateTime(2026, 6, 10, 7)),
      2: FakeImage(addedAt: DateTime(2026, 11, 8, 15)),
      3: FakeImage(addedAt: DateTime(2026, 12, 9, 15)),
      4: FakeImage(folder: 'Pictures/', addedAt: DateTime(2026, 12, 10, 7)),
    });
    final engine = phone.engine();
    expect((await engine.scan().last).foundCount, 0);
    expect(phone.opened, [2, 1, 3, 4]);
  });

  test('images copied from an old phone, some of them read before', () async {
    final moved = DateTime(2026, 12, 9, 7);
    final phone = phoneWith({
      for (var id = 1; id <= 30; id++) id: FakeImage(addedAt: moved),
      31: FakeImage(
        name: 'IMG-20261108-WA0001.jpg',
        words: null,
        addedAt: moved,
      ),
      32: FakeImage(addedAt: DateTime(2026, 6, 10, 7)),
    });
    final engine = phone.engine();
    // Thirty of the crowd are finished by the time of the second search.
    await engine.scan().drain<void>();
    expect(phone.opened.take(2), [31, 32]);
    phone.opened.clear();
    phone.images[33] = FakeImage(addedAt: moved);
    phone.images[34] = FakeImage(addedAt: DateTime(2026, 6, 11, 7));
    await engine.scan().drain<void>();
    expect(phone.opened, [31, 34, 33]);
  });

  group('images by source', () {
    test('are counted while a search is running, without a new list', () async {
      final phone = phoneWith({
        1: FakeImage(),
        2: FakeImage(),
        3: FakeImage(folder: 'Telegram/'),
        4: FakeImage(folder: 'DCIM/Camera/'),
        5: FakeImage(isVideo: true),
      });
      final engine = phone.engine();
      expect(await engine.imagesBySource(), isEmpty);
      const all = {
        MediaSource.whatsapp: 2,
        MediaSource.telegram: 1,
        MediaSource.camera: 1,
      };
      final seen = <ScanStage>{};
      await for (final now in engine.scan()) {
        if (now.stage == ScanStage.listing) continue;
        seen.add(now.stage);
        expect(await engine.imagesBySource(), all, reason: now.stage.name);
      }
      expect(seen, {ScanStage.copies, ScanStage.reading, ScanStage.done});
      // It answers from what is saved, also after the app was closed.
      phone.images[6] = FakeImage();
      expect(await phone.engine().imagesBySource(), all);
    });

    test('grow while the phone is still listing', () async {
      final engine = greetings(1100).engine();
      final counts = <int>{};
      await for (final now in engine.scan()) {
        if (now.stage != ScanStage.listing) break;
        counts.add((await engine.imagesBySource())[MediaSource.whatsapp] ?? 0);
      }
      // Two pages can come while one step is being told.
      expect(counts, containsAll([0, 1100]));
      expect(counts.difference({0, 500, 1000, 1100}), isEmpty);
    });

    test('leave out what is in the bin and what has left', () async {
      final phone = phoneWith({
        1: FakeImage(words: morning),
        2: FakeImage(words: morning, bytes: 2000),
        3: FakeImage(folder: 'Telegram/'),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      await engine.moveToBin(['1']);
      expect(await engine.imagesBySource(), {
        MediaSource.whatsapp: 1,
        MediaSource.telegram: 1,
      });
      await engine.restoreFromBin(['1']);
      phone.images.remove(3);
      await engine.scan().drain<void>();
      expect(await engine.imagesBySource(), {MediaSource.whatsapp: 2});
    });
  });

  group('space by source', () {
    Future<Map<MediaSource, (int, int)>> space(RealEngine engine) async => {
      for (final MapEntry(:key, :value)
          in (await engine.spaceBySource()).entries)
        key: (value.count, value.bytes),
    };

    test('is complete once the list is, and stays so', () async {
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 1000),
        2: FakeImage(bytes: 200),
        3: FakeImage(folder: 'Telegram/', bytes: 30),
        4: FakeImage(folder: 'DCIM/Camera/', bytes: 5000000000),
        5: FakeImage(isVideo: true, bytes: 7),
      });
      final engine = phone.engine();
      expect(await space(engine), isEmpty);
      const all = {
        MediaSource.whatsapp: (2, 1200),
        MediaSource.telegram: (1, 30),
        MediaSource.camera: (1, 5000000000),
      };
      final seen = <ScanStage>{};
      await for (final now in engine.scan()) {
        if (now.stage == ScanStage.listing) continue;
        seen.add(now.stage);
        expect(await space(engine), all, reason: now.stage.name);
      }
      expect(seen, {ScanStage.copies, ScanStage.reading, ScanStage.done});
      // It answers from what is saved, also after the app was closed.
      phone.images[6] = FakeImage();
      expect(await space(phone.engine()), all);
    });

    test('is right after a clean, bringing back and emptying', () async {
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 1000),
        2: FakeImage(words: morning, bytes: 200),
        3: FakeImage(folder: 'Telegram/', bytes: 30),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      await engine.moveToBin(['1', '3']);
      expect(await space(engine), {MediaSource.whatsapp: (1, 200)});
      await engine.restoreFromBin(['1']);
      expect(await space(engine), {MediaSource.whatsapp: (2, 1200)});
      await engine.emptyBin();
      await engine.scan().drain<void>();
      expect(await space(engine), {MediaSource.whatsapp: (2, 1200)});
    });

    test('never reads past the words of the images', () async {
      final phone = greetings(3);
      await phone.engine().scan().drain<void>();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      addTearDown(db.close);
      final plan = await db.rawQuery('''
        EXPLAIN QUERY PLAN SELECT source, count(*), sum(bytes), sum(bytes = 0)
        FROM images WHERE id NOT IN (SELECT id FROM bin WHERE moved = 1)
        GROUP BY source''');
      expect(
        plan.map((row) => row['detail']),
        contains(contains('COVERING INDEX by_place')),
      );
    });

    test('videos from chats, only when all videos may be seen', () async {
      final phone = phoneWith({
        1: FakeImage(isVideo: true, bytes: 7000),
        2: FakeImage(isVideo: true, bytes: 500, folder: 'Telegram/'),
        3: FakeImage(isVideo: true, bytes: 90, folder: 'DCIM/Camera/'),
        4: FakeImage(bytes: 1),
      });
      final engine = phone.engine();
      final videos = (await engine.chatVideos())!;
      expect((videos.count, videos.bytes), (2, 7500));
      phone.videos.granted = false;
      expect(await engine.chatVideos(), isNull);
    });
  });

  test('closing the app halfway loses at most one batch', () async {
    final phone = greetings(100);
    // The app dies after 40 images: those that are open never answer.
    final died = Completer<void>();
    phone.beforeOpening = (id) {
      if (id > 60) return Future.value();
      if (!died.isCompleted) died.complete();
      return Completer<void>().future;
    };
    final before = phone.engine();
    unawaited(before.scan().drain<void>());
    await died.future;
    final openedBefore = phone.opened.toSet();

    phone
      ..beforeOpening = null
      ..opened.clear();
    final after = phone.engine();
    expect(await found(after), isNotEmpty, reason: 'results are still there');
    final progress = await after.scan().toList();
    final again = phone.opened.where(openedBefore.contains);
    expect(again.length, lessThanOrEqualTo(StagedScan.batchSize));
    expect({...openedBefore, ...phone.opened}, hasLength(100));
    final reading = progress.firstWhere((p) => p.stage == ScanStage.reading);
    expect(reading.done, greaterThan(40 - StagedScan.batchSize));
    expect(progress.last.stage, ScanStage.done);
    expect(progress.last.foundCount, 100);
  });

  test('stops quickly when asked and goes on from there', () async {
    final phone = greetings(50);
    final engine = phone.engine();
    final first = <ScanProgress>[];
    phone.beforeOpening = (id) async {
      if (phone.opened.length == 20) await engine.cancelScan();
    };
    await engine.scan().forEach(first.add);
    expect(first.last.stage, ScanStage.cancelled);
    expect(phone.opened.length, lessThanOrEqualTo(21));
    expect(first.last.done, phone.opened.length);

    phone.beforeOpening = null;
    final last = await engine.scan().last;
    expect(last.stage, ScanStage.done);
    expect(phone.opened, hasLength(50), reason: 'none is opened twice');
  });

  test('stopping many times never leaves an image out', () async {
    final phone = greetings(12);
    final engine = phone.engine();
    phone.beforeOpening = (_) => engine.cancelScan();
    for (var i = 0; i < 20; i++) {
      await engine.scan().drain<void>();
    }
    expect(phone.opened.toSet(), hasLength(12));
    expect((await engine.scan().last).foundCount, 12);
  });

  test('a second scan ends the first', () async {
    final engine = greetings(30).engine();
    final first = engine.scan().toList();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect((await engine.scan().last).stage, ScanStage.done);
    expect((await first).last.stage, ScanStage.cancelled);
  });

  test('a listener that leaves ends the scan', () async {
    final phone = greetings(50);
    final engine = phone.engine();
    await engine.scan().firstWhere((p) => p.stage == ScanStage.reading);
    final opened = phone.opened.length;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(phone.opened, hasLength(opened));
  });

  test('finished images are skipped, new and changed ones are read', () async {
    final phone = greetings(5);
    final engine = phone.engine();
    await engine.scan().drain<void>();
    phone.opened.clear();
    await engine.scan().drain<void>();
    expect(phone.opened, isEmpty);

    phone.images[6] = FakeImage(words: bill);
    phone.images[2]!
      ..changedAt = 2
      ..words = bill;
    phone.images.remove(1);
    await engine.scan().drain<void>();
    expect(phone.opened, unorderedEquals([2, 6]));
    final now = await found(engine);
    expect(now.keys, unorderedEquals(['2', '3', '4', '5', '6']));
    expect(now['2']!.shelf, Shelf.protected);

    phone.opened.clear();
    await engine.scan(fresh: true).drain<void>();
    expect(phone.opened, hasLength(5));
  });

  group('copies', () {
    test('only files of one size are compared', () async {
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 500, content: 'a'),
        2: FakeImage(
          words: morning,
          bytes: 500,
          content: 'a',
          addedAt: DateTime(2026, 6, 9),
        ),
        3: FakeImage(words: morning, bytes: 500, content: 'b'),
        4: FakeImage(words: morning, bytes: 700),
        5: FakeImage(folder: 'DCIM/Camera/', bytes: 500, content: 'a'),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(phone.hashed, unorderedEquals([1, 2, 3]));
      final now = await found(engine);
      expect(now['1']!.copyGroup, '2', reason: 'the oldest is kept');
      expect(now['1']!.tickedInAdvance, isTrue);
      expect(now['2']!.isBestCopy, isTrue);
      expect(now['2']!.tickedInAdvance, isFalse);
      expect(now['3']!.copyGroup, isNull);
      expect(now['5']!.copyGroup, isNull);

      phone.hashed.clear();
      await engine.scan().drain<void>();
      expect(phone.hashed, isEmpty, reason: 'the keys are remembered');
    });

    test('of equal files only one is opened', () async {
      final phone = phoneWith({
        for (var id = 1; id <= 20; id++)
          id: FakeImage(words: morning, bytes: 1000 + id),
        for (final id in [30, 31, 32])
          id: FakeImage(words: morning, bytes: 500, content: 'a', pattern: 70),
        for (final id in [40, 10])
          id: FakeImage(words: bill, bytes: 600, content: 'b', pattern: 80),
      });
      final engine = phone.engine();
      final last = await engine.scan().last;
      expect((last.done, last.total), (24, 24));
      // Those that are open at the same moment may both be read.
      expect(phone.opened, isNot(contains(10)));
      final now = await found(engine);
      expect(now['10']!.guards, [Guard.bill]);
      final copies = [
        for (final id in [30, 31, 32]) now['$id']!,
      ];
      expect(copies.where((f) => f.isBestCopy), hasLength(1));
      expect(copies.where((f) => f.tickedInAdvance), hasLength(2));

      // One more arrives after the scan.
      phone.opened.clear();
      phone.images[50] = FakeImage(
        words: morning,
        bytes: 500,
        content: 'a',
        pattern: 70,
      );
      expect((await engine.scan().last).done, 25);
      expect(phone.opened, isEmpty);
      expect((await found(engine))['50']!.copyGroup, isNotNull);
    });

    test('nothing is ticked before it has been opened', () async {
      final phone = phoneWith({
        1: FakeImage(bytes: 500, content: 'a'),
        2: FakeImage(bytes: 500, content: 'a'),
      });
      final engine = phone.engine();
      Map<String, Finding>? early;
      phone.beforeOpening = (_) async => early ??= await found(engine);
      await engine.scan().drain<void>();
      expect(early, hasLength(2));
      expect(early!.values.where((f) => f.tickedInAdvance), isEmpty);
      final now = await found(engine);
      expect(now.values.where((f) => f.tickedInAdvance), hasLength(1));
    });

    test('a smaller copy is found once both have been opened', () async {
      final phone = phoneWith({
        1: FakeImage(words: 'sky and the sea', pattern: 7, bytes: 900),
        2: FakeImage(
          words: 'sky and the sea',
          pattern: 7,
          bytes: 300,
          width: 500,
        ),
        3: FakeImage(words: 'sky and the hill', pattern: 7, width: 400),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final now = await found(engine);
      expect(now['1']!.isBestCopy, isTrue);
      expect(now['2']!.copyGroup, '1');
      expect(now['2']!.tickedInAdvance, isTrue);
      expect(now['3']!.copyGroup, '1');
      expect(now['3']!.tickedInAdvance, isFalse, reason: 'other words');

      // The best copy leaves, so the next one takes its place.
      phone.images.remove(1);
      await engine.scan().drain<void>();
      final later = await found(engine);
      expect(later['2']!.isBestCopy, isTrue);
      expect(later['3']!.copyGroup, '2');
    });

    test('a received photo with camera details leaves its group', () async {
      final phone = phoneWith({
        for (final id in [1, 2])
          id: FakeImage(bytes: 500, content: 'a', camera: 'Some camera'),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final now = await found(engine);
      expect(now['1']!.guards, [Guard.takenWithCamera]);
      expect(now['1']!.copyGroup, isNull);
    });
  });

  group('what the person wants', () {
    test('Keep is remembered after closing, fresh scans and moves', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      await engine.keep(['2']);
      Future<void> check(RealEngine engine, String id) async {
        final kept = (await found(engine))[id]!;
        expect(kept.guards, contains(Guard.keptByUser));
        expect(kept.tickedInAdvance, isFalse);
      }

      await check(engine, '2');
      final again = phone.engine();
      await again.scan(fresh: true).drain<void>();
      await check(again, '2');

      phone.images[2]!.changedAt = 9;
      await again.scan().drain<void>();
      await check(again, '2');
    });

    test('Keep during a scan is not lost', () async {
      final phone = greetings(4);
      final engine = phone.engine();
      phone.beforeOpening = (id) => engine.keep(['$id']);
      final last = await engine.scan().last;
      expect(last.foundCount, 0);
      expect((await found(engine)).values.map((f) => f.shelf).toSet(), {
        Shelf.protected,
      });
    });

    group('learns from Keep', () {
      FakeImage card({int width = 1000, int pattern = 7, String? content}) =>
          FakeImage(
            words: morning,
            pattern: pattern,
            width: width,
            bytes: 100 * width + pattern,
            content: content,
          );

      void expectSafe(Finding? finding) {
        expect(finding!.shelf, Shelf.protected);
        expect(finding.guards, [Guard.keptByUser]);
        expect(finding.tickedInAdvance, isFalse);
      }

      void expectCopy(Finding? finding) {
        expect(finding!.shelf, Shelf.copies);
        expect(finding.isBestCopy, isFalse);
        expect(finding.tickedInAdvance, isTrue);
      }

      void expectStays(Finding? finding) {
        expect(finding!.shelf, Shelf.copies);
        expect(finding.isBestCopy, isTrue);
        expect(finding.guards, isEmpty, reason: 'nobody chose to keep it');
        expect(finding.tickedInAdvance, isFalse);
      }

      test('only the image itself and the best copy are spared', () async {
        for (final kept in ['1', '3']) {
          final phone = phoneWith({
            1: card(content: 'a'),
            2: card(content: 'a'),
            3: card(width: 500),
            4: card(width: 400),
            5: card(pattern: 8),
          });
          final engine = phone.engine();
          await engine.scan().drain<void>();
          expect((await found(engine))['1']!.isBestCopy, isTrue);

          await engine.keep([kept]);
          Future<void> check() async {
            final now = await found(engine);
            for (final id in ['1', '2', '3', '4']) {
              if (id == kept) {
                expectSafe(now[id]);
              } else if (id == '1') {
                expectStays(now[id]);
              } else {
                expectCopy(now[id]);
              }
            }
            expect(now['5']!.tickedInAdvance, isTrue, reason: 'another one');
          }

          await check();
          await engine.scan().drain<void>();
          await check();
          await engine.scan(fresh: true).drain<void>();
          await check();
        }
      });

      test('the last copy is safe once the best one has left', () async {
        final phone = phoneWith({1: card(), 2: card(width: 500)});
        final engine = phone.engine();
        await engine.scan().drain<void>();
        await engine.keep(['1']);
        expectCopy((await found(engine))['2']);
        phone.images.remove(1);
        await engine.scan().drain<void>();
        expectSafe((await found(engine))['2']);
      });

      test(
        'keeping the smaller copy leaves the larger one, unticked',
        () async {
          final phone = phoneWith({1: card(), 2: card(width: 500)});
          final engine = phone.engine();
          await engine.scan().drain<void>();
          await engine.keep(['2']);
          final now = await found(engine);
          expectSafe(now['2']);
          expectStays(now['1']);
        },
      );

      test('a copy that arrives later is recognised, also when the kept one '
          'is gone and everything is read afresh', () async {
        final phone = phoneWith({1: card()});
        final engine = phone.engine();
        await engine.scan().drain<void>();
        await engine.keep(['1']);
        phone.images
          ..remove(1)
          ..[2] = card(width: 500)
          ..[3] = card(pattern: 8);
        await engine.scan().drain<void>();
        expectSafe((await found(engine))['2']);

        final again = phone.engine();
        await again.scan(fresh: true).drain<void>();
        final now = await found(again);
        expectSafe(now['2']);
        expect(now['3']!.tickedInAdvance, isTrue);
      });

      test('an image kept before it was opened teaches once it is', () async {
        final phone = phoneWith({1: card(), 2: card(width: 500)});
        final engine = phone.engine();
        phone.beforeOpening = (id) async {
          if (id == 2) await engine.keep(['2']);
        };
        await engine.scan().drain<void>();
        expectStays((await found(engine))['1']);
      });

      test('an extra file with the same bytes is still a copy', () async {
        final phone = phoneWith({
          1: card(content: 'a'),
          2: card(content: 'a'),
          3: card(content: 'a'),
        });
        final engine = phone.engine();
        await engine.scan().drain<void>();
        final best = (await found(engine)).values
            .firstWhere((f) => f.isBestCopy);
        await engine.keep([best.item.id]);
        final now = await found(engine);
        expectSafe(now.remove(best.item.id));
        expect(now.values.map((f) => f.shelf), everyElement(Shelf.copies));
        expect(now.values.where((f) => f.tickedInAdvance), hasLength(2));
      });

      test('a second file of a kept image is not asked about again', () async {
        // Too plain or too different to compare by their looks.
        final phone = phoneWith({
          for (final id in [1, 2])
            id: FakeImage(
              words: 'Good morning parents, school is closed',
              bytes: 500,
              content: 'a',
            ),
        });
        final engine = phone.engine();
        await engine.scan().drain<void>();
        expect((await found(engine))['2']!.shelf, Shelf.notSure);
        await engine.keep(['1']);
        expectSafe((await found(engine))['2']);
      });

      test('erasing the app data forgets it', () async {
        final phone = phoneWith({1: card(), 2: card(width: 500)});
        final engine = phone.engine();
        await engine.scan().drain<void>();
        await engine.keep(['1']);
        await engine.wipeAppData();
        await engine.scan().drain<void>();
        expect((await found(engine))['2']!.tickedInAdvance, isTrue);
      });
    });

    test('a new favourite is safe without being opened again', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      phone.opened.clear();
      phone.images[2]!.isFavourite = true;
      expect((await engine.scan().last).foundCount, 2);
      expect((await found(engine))['2']!.guards, [Guard.favourite]);
      phone.images[2]!.isFavourite = false;
      expect((await engine.scan().last).foundCount, 3);
      expect(phone.opened, isEmpty);
    });

    test('a card moved to a folder of their own is not ticked', () async {
      // As J138 in the second exam.
      final phone = phoneWith({
        for (var id = 1; id <= 2; id++)
          id: FakeImage(
            words: morning,
            bytes: 1000 + id,
            name: 'IMG-20260610-WA000$id.jpg',
          ),
      });
      final engine = phone.engine();
      expect((await engine.scan().last).foundCount, 2);
      phone.images[2]!.folder = 'Pictures/Family/';
      expect((await engine.scan().last).foundCount, 1);
      final own = (await found(engine))['2']!;
      expect(own.shelf, Shelf.protected);
      expect(own.guards, [Guard.keptByUser]);
    });

    test('an equal file outside their own folder may still go', () async {
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 500, content: 'a'),
        2: FakeImage(
          words: morning,
          bytes: 500,
          content: 'a',
          folder: 'Pictures/Family/',
          name: 'IMG-20260610-WA0002.jpg',
        ),
      });
      final engine = phone.engine();
      await engine.scan().drain<void>();
      final all = await found(engine);
      expect(all['2']!.guards, [Guard.keptByUser]);
      expect(all['2']!.tickedInAdvance, isFalse);
      expect(all['1']!.guards, isEmpty);
    });

    test('erasing leaves nothing behind', () async {
      final phone = greetings(20);
      final engine = phone.engine();
      phone.beforeOpening = (id) async {
        if (id == 10) unawaited(engine.wipeAppData());
      };
      await engine.keep(['1']);
      expect((await engine.scan().last).stage, ScanStage.cancelled);
      expect(await engine.shelves(), isEmpty);
      phone.beforeOpening = null;
      expect((await engine.scan().last).foundCount, 20, reason: 'not kept');
    });
  });

  test('whoever asks while the data is erased hears that it is gone', () async {
    // Found by blind taps (A49): the shelves were read when the database closed.
    final questions = <String, Future<Object?> Function(RealEngine)>{
      'shelves': (engine) => engine.shelves(),
      'festivals': (engine) => engine.festivals(),
      'findings': (engine) => engine.findings(Shelf.goodMorning),
      'spaceBySource': (engine) => engine.spaceBySource(),
      'screenshotSummary': (engine) => engine.screenshotSummary(),
      'screenshots': (engine) => engine.screenshots(),
      'videoSummary': (engine) => engine.videoSummary(),
      'year': (engine) => engine.year(2026),
    };
    // At any moment of the erasing.
    for (var steps = 0; steps < 40; steps++) {
      final engine = greetings(3).engine();
      // Opens the database. What is in it does not matter here.
      await engine.shelves();
      final answers = Future.wait(<Future<void>>[
        for (final MapEntry(key: name, value: ask) in questions.entries)
          expectLater(ask(engine), completes, reason: '$name, $steps steps'),
      ]);
      for (var step = 0; step < steps; step++) {
        await Future<void>.value();
      }
      await engine.wipeAppData();
      await answers;
      expect(await engine.shelves(), isEmpty);
    }
  });

  test('the words of a bill are not stored, and it stays safe', () async {
    final phone = phoneWith({
      1: FakeImage(words: bill, bytes: 500, content: 'a'),
      2: FakeImage(words: bill, bytes: 500, content: 'a'),
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    expect((await found(engine))['1']!.guards, [Guard.bill]);
    final file = File('${phone.folder.path}/scan.db').readAsBytesSync();
    expect(String.fromCharCodes(file).contains('88213'), isFalse);

    // A new verdict without the words, once as a favourite and once not.
    phone.images[1]!.isFavourite = true;
    await engine.scan().drain<void>();
    phone.images[1]!.isFavourite = false;
    await engine.scan().drain<void>();
    expect((await found(engine))['1']!.guards, [Guard.bill]);
  });

  group('images that cannot be opened', () {
    test('do not hold up the others, and are left alone in the end', () async {
      final phone = greetings(5);
      phone.images[3]!.words = null;
      final engine = phone.engine();
      for (var i = 0; i < 5; i++) {
        final last = await engine.scan().last;
        expect(last.stage, ScanStage.done);
        expect(last.done, 5);
        expect(last.foundCount, 4);
      }
      expect(phone.opened.where((id) => id == 3), hasLength(3));
    });

    test('an error with one image is not the end', () async {
      final phone = greetings(5);
      phone.beforeOpening = (id) async {
        if (id == 3) throw PlatformException(code: 'IOException');
      };
      final last = await phone.engine().scan().last;
      expect(last.stage, ScanStage.done);
      expect(last.foundCount, 4);
    });

    test('losing the permission is, and nothing is lost', () async {
      final reported = <FlutterErrorDetails>[];
      final before = FlutterError.onError;
      FlutterError.onError = reported.add;
      addTearDown(() => FlutterError.onError = before);
      final phone = greetings(40);
      phone.beforeOpening = (id) async {
        if (id > 10) return;
        phone.granted = false;
        throw PlatformException(code: 'SecurityException');
      };
      final engine = phone.engine();
      expect((await engine.scan().last).stage, ScanStage.failed);
      expect(reported, hasLength(1));
      phone
        ..granted = true
        ..beforeOpening = null;
      expect((await engine.scan().last).foundCount, 40);
    });
  });

  test('it never counts more images than there are', () async {
    // Equal files, some of which are open at the same time.
    final phone = FakePhone({
      for (var id = 1; id <= 60; id++)
        id: FakeImage(
          words: 'Good Morning\nHave a nice day',
          content: 'file ${id ~/ 3}',
          bytes: 1000 + id ~/ 3,
        ),
    });
    addTearDown(phone.throwAway);
    await for (final now in phone.engine().scan()) {
      expect(now.done, lessThanOrEqualTo(now.total));
    }
  });
}
