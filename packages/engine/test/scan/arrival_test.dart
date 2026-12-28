import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/year_count.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';
import 'old_database.dart';

/// A phone on which every image was put on 27 December 2026.
void main() {
  setUpAll(sqfliteFfiInit);

  final moved = DateTime(2026, 12, 27, 15);

  FakePhone movedPhone() {
    FakeImage image(int bytes, String name, String words, [String? folder]) =>
        FakeImage(
          name: name,
          words: words,
          bytes: bytes,
          folder: folder ?? whatsapp,
          addedAt: moved,
        );
    final phone = FakePhone({
      1: image(1, 'IMG-20260101-WA0001.jpg', 'Happy New Year 2026'),
      2: image(2, 'IMG-20261108-WA0002.jpg', 'Happy Diwali'),
      3: image(3, 'IMG-20251020-WA0003.jpg', 'Happy Diwali'),
      // This name says nothing, so the phone's time is all there is.
      4: image(4, 'card.jpg', 'Happy New Year'),
      5: image(5, 'IMG-20261227-WA0005.jpg', 'Good Morning\nHave a nice day'),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<Map<String, Finding>> festivals(RealEngine engine) async => {
    for (final finding in await engine.findings(Shelf.festivals))
      finding.item.id: finding,
  };

  Future<void> expectRight(RealEngine engine) async {
    final found = await festivals(engine);
    expect(
      {for (final f in found.values) f.item.id: f.festivalKey},
      {
        '1': 'new-year-2026',
        '2': 'diwali-2026',
        '3': 'diwali-2025',
        '4': 'new-year-2027',
      },
    );
    expect(found.values.every((f) => f.tickedInAdvance), isTrue);
    expect(found['2']!.item.addedAt, DateTime(2026, 11, 8, 12));
    expect(found['4']!.item.addedAt, moved);
    // The newest first, by the day that the person reads.
    expect(found.keys, ['4', '2', '1', '3']);
    final mornings = await engine.findings(Shelf.goodMorning);
    expect(mornings.single.item.addedAt, moved);
  }

  test('festivals and dates go by the day in the file name', () async {
    final engine = movedPhone().engine();
    await engine.scan().drain<void>();
    await expectRight(engine);
  });

  test('after an update it is right at once, and nothing is opened', () async {
    final phone = movedPhone();
    final before = phone.engine();
    await before.scan().drain<void>();
    await before.finishSearch();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    // As the version before has left them.
    await db.rawUpdate(
      "UPDATE images SET shelf = 'notSure', festival_key = NULL, ticked = 0 "
      "WHERE id IN ('2', '3')",
    );
    await db.rawUpdate(
      "UPDATE images SET festival_key = 'new-year-2027' WHERE id = '1'",
    );
    await forgetArrivals(db);
    await db.execute('PRAGMA user_version = 12');
    await db.close();
    phone.opened.clear();
    phone.closer.clear();

    final engine = phone.engine();
    await expectRight(engine);
    expect(phone.opened, isEmpty);
    expect(phone.closer, isEmpty);
  });

  test(
    'after an update sayings and names are on their shelves at once',
    () async {
      final phone = FakePhone({
        1: FakeImage(words: 'The tree that bends survives the storm', bytes: 1),
        2: FakeImage(words: 'Happy Birthday Tanvi', bytes: 2),
      });
      addTearDown(phone.throwAway);
      final before = phone.engine();
      await before.scan().drain<void>();
      await before.finishSearch();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await db.execute("UPDATE images SET shelf = 'notSure', ticked = 0");
      await db.execute('PRAGMA user_version = 15');
      await db.close();
      phone.opened.clear();

      final engine = phone.engine();
      // Since C38 a plain saying on a card from a chat is ticked. A birthday
      // card with a name never is.
      for (final (id, shelf, ticked) in [
        ('1', Shelf.quotes, true),
        ('2', Shelf.birthdays, false),
      ]) {
        final found = (await engine.findings(shelf)).single;
        expect(found.item.id, id);
        expect(found.tickedInAdvance, ticked);
      }
      expect(phone.opened, isEmpty);
    },
  );

  test('the time stays as it is when the name says the same day', () {
    final at = DateTime(2026, 3, 5, 23, 10);
    DateTime came(String name) => cameAt(name: name, addedAt: at);
    expect(came('IMG-20260305-WA0001.jpg'), at);
    expect(came('image.jpg'), at);
    // No image comes before the day that it is named after.
    expect(came('New-Year-20270101.jpg'), at);
    expect(came('IMG-20260201-WA0001.jpg'), DateTime(2026, 2, 1, 12));
  });
}
