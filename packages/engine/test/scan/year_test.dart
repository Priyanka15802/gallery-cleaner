import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/year_count.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../rules/read_rule_book.dart';
import 'fake_phone.dart';

const String morning = 'Good Morning\nHave a nice day';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    expect((await engine.scan().last).stage, ScanStage.done);
    return engine;
  }

  /// Greetings from three days of 2026, and one from 2025.
  Map<int, FakeImage> someYears() => {
    1: FakeImage(words: morning, bytes: 1, addedAt: DateTime(2025, 12, 31, 23)),
    2: FakeImage(words: morning, bytes: 2, addedAt: DateTime(2026)),
    3: FakeImage(words: morning, bytes: 3, addedAt: DateTime(2026, 3, 5, 7)),
    4: FakeImage(words: morning, bytes: 4, addedAt: DateTime(2026, 3, 5, 23)),
    5: FakeImage(
      words: 'Happy Diwali',
      bytes: 5,
      addedAt: DateTime(2026, 11, 8),
    ),
    // None of these is counted.
    6: FakeImage(
      words: 'Electricity Bill\nAmount due Rs 1,240\nBill No 88213',
      bytes: 6,
      addedAt: DateTime(2026, 3, 5, 8),
    ),
    7: FakeImage(bytes: 7, addedAt: DateTime(2026, 3, 5, 9)),
    8: FakeImage(
      words: 'Jai Shri Ram',
      bytes: 8,
      addedAt: DateTime(2026, 3, 5, 9),
    ),
    9: FakeImage(isVideo: true, bytes: 9, addedAt: DateTime(2026, 3, 5, 9)),
  };

  void expectSome2026(YearInForwards? year) {
    expect(year!.year, 2026);
    expect(year.counts, {Shelf.goodMorning: 3, Shelf.festivals: 1});
    expect(year.byMonth, [1, 0, 2, 0, 0, 0, 0, 0, 0, 0, 1, 0]);
    expect(year.busiestDay, DateTime(2026, 3, 5));
    expect(year.busiestDayCount, 2);
    expect(year.topFestivalKey, 'diwali-2026');
    expect(year.topFestivalCount, 1);
  }

  test('counts each kind by the day it came', () async {
    final phone = phoneWith(someYears());
    final engine = await searched(phone);
    expectSome2026(await engine.year(2026));
    expect((await engine.year(2025))!.counts, {Shelf.goodMorning: 1});
    expect(await engine.year(2024), isNull);
    expect(await engine.year(2027), isNull);
    // Also after the app was closed.
    expectSome2026(await phone.engine().year(2026));
  });

  test('says nothing until a search has finished', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 30; id++) id: FakeImage(words: morning, bytes: id),
    });
    final engine = phone.engine();
    expect(await engine.year(2026), isNull);
    await for (final now in engine.scan()) {
      if (now.stage == ScanStage.done) break;
      expect(await engine.year(2026), isNull, reason: now.stage.name);
      if (now.foundCount > 0) await engine.cancelScan();
    }
    expect(await engine.year(2026), isNull);
    await engine.scan().drain<void>();
    expect((await engine.year(2026))!.total, 30);
    // A search from the beginning forgets the last one.
    await engine.scan(fresh: true).firstWhere((p) {
      return p.stage == ScanStage.listing;
    });
    expect(await engine.year(2026), isNull);
  });

  test('every copy counts as the file it is', () async {
    final engine = await searched(
      phoneWith({
        for (var id = 1; id <= 3; id++)
          id: FakeImage(words: morning, bytes: 50, content: 'same', pattern: 7),
      }),
    );
    expect((await engine.year(2026))!.counts, {Shelf.goodMorning: 3});
  });

  test('what was moved to the bin counts once, for good', () async {
    final phone = phoneWith(someYears());
    var engine = await searched(phone);
    await engine.moveToBin(['3', '4', '5', '7']);
    expectSome2026(await engine.year(2026));
    // Looking at the bin again notes nothing twice.
    await engine.binState();
    expectSome2026(await engine.year(2026));
    await engine.restoreFromBin(['3']);
    expectSome2026(await engine.year(2026));
    await engine.emptyBin();
    expectSome2026(await engine.year(2026));
    await engine.scan().drain<void>();
    expectSome2026(await engine.year(2026));
    await engine.moveToBin(['3']);
    await engine.scan(fresh: true).drain<void>();
    engine = phone.engine();
    expectSome2026(await engine.year(2026));
    // One that comes back after that is found again, and still counts once.
    await engine.restoreFromBin(['3']);
    await engine.scan().drain<void>();
    expectSome2026(await engine.year(2026));
  });

  test('once an image has left the phone, its id is forgotten', () async {
    final phone = phoneWith(someYears());
    final engine = await searched(phone);
    await engine.moveToBin(['3', '5']);
    await engine.emptyBin();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    addTearDown(db.close);
    expect(await db.query('binned_forwards', orderBy: 'day'), [
      {
        'id': null,
        'shelf': 'goodMorning',
        'day': 20260305,
        'day_is_sure': 1,
        'festival_key': null,
      },
      {
        'id': null,
        'shelf': 'festivals',
        'day': 20261108,
        'day_is_sure': 1,
        'festival_key': 'diwali-2026',
      },
    ]);
  });

  test('erasing the data erases the years too', () async {
    final phone = phoneWith(someYears());
    final engine = await searched(phone);
    await engine.moveToBin(['3']);
    await engine.wipeAppData();
    expect(await engine.year(2026), isNull);
  });

  group('after a move to a new phone', () {
    final moved = DateTime(2026, 11, 7, 15);

    test('the day in the name counts', () async {
      final engine = await searched(
        phoneWith({
          for (var id = 1; id <= 25; id++)
            id: FakeImage(
              name: 'IMG-20250${id <= 20 ? 3 : 4}10-WA00${id + 10}.jpg',
              words: morning,
              bytes: id,
              addedAt: moved,
            ),
          26: FakeImage(
            name: 'IMG-20251020-WA0001.jpg',
            words: 'Happy Diwali',
            bytes: 26,
            addedAt: moved,
          ),
        }),
      );
      expect(await engine.year(2026), isNull);
      final year = (await engine.year(2025))!;
      expect(year.total, 26);
      expect(year.byMonth, [0, 0, 20, 5, 0, 0, 0, 0, 0, 1, 0, 0]);
      expect(year.busiestDay, DateTime(2025, 3, 10));
      expect(year.topFestivalKey, 'diwali-2025');
    });

    test('without one there is no month, day or festival', () async {
      final phone = phoneWith({
        for (var id = 1; id <= 30; id++)
          id: FakeImage(
            words: id.isEven ? morning : 'Happy Diwali',
            bytes: id,
            addedAt: moved,
          ),
      });
      final engine = await searched(phone);
      Future<void> check(int count) async {
        final year = (await engine.year(2026))!;
        expect(year.total, count);
        expect(year.byMonth, everyElement(0));
        expect((year.busiestDay, year.busiestDayCount), (null, 0));
        expect((year.topFestivalKey, year.topFestivalCount), (null, 0));
      }

      await check(30);
      // The few that are left after a clean are no surer than before.
      await engine.moveToBin([for (var id = 1; id <= 25; id++) '$id']);
      await check(30);
      await engine.emptyBin();
      await engine.scan().drain<void>();
      await check(30);
    });

    test('images that left in another app do not make the rest sure', () async {
      final phone = phoneWith({
        for (var id = 1; id <= 30; id++)
          id: FakeImage(words: morning, bytes: id, addedAt: moved),
      });
      final engine = await searched(phone);
      phone.images.removeWhere((id, _) => id > 5);
      await engine.scan().drain<void>();
      final year = (await engine.year(2026))!;
      expect((year.total, year.busiestDay), (5, null));
    });
  });

  group('the day an image came', () {
    Arrival arrival(String name, DateTime at, {bool isCrowded = false}) =>
        arrivalOf(name: name, addedAt: at, isCrowded: isCrowded);

    test('is that of the name, even when many came at once', () {
      expect(
        arrival(
          'IMG-20260305-WA0001.jpg',
          DateTime(2026, 3, 5, 9),
          isCrowded: true,
        ),
        (day: DateTime(2026, 3, 5), isSure: true),
      );
    });

    test('is never earlier than a date in the name allows', () {
      final at = DateTime(2026, 3, 5, 23);
      expect(arrival('photo_2026-03-06_00-10-11.jpg', at).day.day, 6);
      expect(arrival('New-Year-20270101.jpg', at), (
        day: DateTime(2026, 3, 5),
        isSure: true,
      ));
      expect(arrival('New-Year-20270101.jpg', at, isCrowded: true), (
        day: DateTime(2026, 3, 5),
        isSure: false,
      ));
    });

    test('decides the festival', () {
      final festivals = readRuleBook().festivals;
      String? on(DateTime day, String key) =>
          festivalOn((day: day, isSure: true), key, festivals);
      expect(on(DateTime(2025, 10, 20), 'diwali-2026'), 'diwali-2025');
      expect(on(DateTime(2025, 6, 10), 'diwali-2026'), isNull);
      expect(on(DateTime(2026, 11, 8), 'no-such-day-2026'), isNull);
      // A wish for the new year often comes in the old one.
      expect(on(DateTime(2025, 12, 31), 'new-year-2026'), 'new-year-2026');
    });
  });

  test('on equal terms the first day counts', () {
    final count = YearCount(2026);
    for (final day in [9, 3, 9, 3, 5]) {
      count.add(Shelf.quotes, (
        day: DateTime(2026, 5, day),
        isSure: true,
      ), null);
    }
    expect(count.result()!.busiestDay, DateTime(2026, 5, 3));
  });
}
