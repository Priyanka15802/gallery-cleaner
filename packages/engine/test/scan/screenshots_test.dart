import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';
import 'old_database.dart';

const String settings = 'Settings\nBluetooth\nDisplay and brightness';

void main() {
  setUpAll(sqfliteFfiInit);

  FakeImage shot(String words, int bytes, {int day = 1, String? content}) =>
      FakeImage(
        words: words,
        bytes: bytes,
        content: content,
        folder: 'Pictures/Screenshots/',
        addedAt: DateTime(2026, 3, day, 8),
      );

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Map<int, FakeImage> some() => {
    1: shot(settings, 1, day: 9),
    2: shot('Game over\nHigh score\nPlay again', 2, day: 3),
    3: shot('Humidity\nSunrise\nSunset', 4, day: 6),
    // Kept safe: a payment, a chat, and one that cannot be understood.
    4: shot('Payment successful\nPaid Rs 1,250 to Sharma Medical', 8),
    5: shot('Rohit\nonline\nkal ka plan kya hai', 16),
    6: shot('wmmb Gun', 32),
    // On another shelf.
    7: shot('Good morning\nHave a nice day', 64),
    // No screenshot.
    8: FakeImage(words: settings, bytes: 128),
  };

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    expect((await engine.scan().last).stage, ScanStage.done);
    return engine;
  }

  Future<List<String>> offered(RealEngine engine) async => [
    for (final found in await engine.screenshots()) found.item.id,
  ];

  Future<(int, int, int)> summary(RealEngine engine) async {
    final now = await engine.screenshotSummary();
    return (now.count, now.bytes, now.keptSafeCount);
  }

  test('the oldest come first, and none is ticked', () async {
    final phone = phoneWith(some());
    final engine = phone.engine();
    expect(await summary(engine), (0, 0, 0));
    await engine.scan().drain<void>();
    expect(await offered(engine), ['2', '3', '1']);
    expect(await summary(engine), (3, 7, 3));
    final found = await engine.screenshots();
    expect(found.any((f) => f.tickedInAdvance), isFalse);
    expect(found.every((f) => f.guards.isEmpty), isTrue);
    expect((await engine.screenshots(offset: 1, limit: 1)).single.item.id, '3');
    // Also after the app was closed.
    expect(await offered(phone.engine()), ['2', '3', '1']);
  });

  test('only those that are offered get a careful look', () async {
    final phone = phoneWith(some());
    final engine = await searched(phone);
    expect(phone.opened, hasLength(8));
    expect(phone.read, hasLength(8));
    final looks = phone.closer.length;
    await offered(engine);
    await summary(engine);
    expect(phone.opened, hasLength(8));
    expect(phone.closer, hasLength(looks));
    expect(phone.closer, unorderedEquals([1, 2, 3]));
  });

  test(
    'one with somebody far away is kept, and one without a look waits',
    () async {
      final phone = phoneWith(some());
      phone.images[1]!.closer = const CloserLook(showsPerson: true);
      phone.images[3]!.closer = null;
      final engine = await searched(phone);
      expect(await offered(engine), ['2']);
      // The person counts among those kept safe.
      expect((await engine.screenshotSummary()).keptSafeCount, greaterThan(3));

      phone.images[3]!.closer = const CloserLook();
      await engine.scan().drain<void>();
      expect(await offered(engine), ['2', '3']);
      expect(await summary(engine), (2, 6, 4));
    },
  );

  test('copies are on their own shelf, not here', () async {
    final engine = await searched(
      phoneWith({
        1: shot(settings, 5, content: 'same'),
        2: shot(settings, 5, day: 2, content: 'same'),
        3: shot('Humidity\nSunrise\nSunset', 7),
      }),
    );
    expect(await engine.findings(Shelf.copies), hasLength(2));
    expect(await offered(engine), ['3']);
    expect(await summary(engine), (1, 7, 0));
  });

  test('keep, the bin and back', () async {
    final engine = await searched(phoneWith(some()));
    await engine.keep(['2']);
    expect(await offered(engine), ['3', '1']);
    expect(await summary(engine), (2, 5, 4));
    expect((await engine.moveToBin(['1'])).changedIds, ['1']);
    expect(await offered(engine), ['3']);
    expect(await summary(engine), (1, 4, 4));
    await engine.restoreFromBin(['1']);
    expect(await offered(engine), ['3', '1']);
  });

  test('one with writing that the phone does not know is left out', () async {
    final phone = phoneWith(some());
    phone.images[3]!.hasStrangeWriting = true;
    final engine = await searched(phone);
    expect(await offered(engine), ['2', '1']);
    expect(await summary(engine), (2, 3, 4));
    expect(phone.closer, unorderedEquals([1, 2]));
    // Also when it is decided again.
    await engine.keep(['2']);
    expect(await offered(phone.engine()), ['1']);
  });

  Future<void> goBackTo(int version, FakePhone phone) async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    await forgetArrivals(db);
    if (version < 9) await forgetScreenshots(db);
    await db.execute('PRAGMA user_version = $version');
    await db.close();
    phone.opened.clear();
    phone.closer.clear();
  }

  for (final (version, again) in [
    (8, [1, 2, 3, 4, 5, 6]),
    (10, [1, 2, 3, 4]),
  ]) {
    test('after an update from $version the next search reads them '
        'again', () async {
      final phone = phoneWith(some());
      await (await searched(phone)).finishSearch();
      phone.images[3]!.hasStrangeWriting = true;
      await goBackTo(version, phone);

      final engine = phone.engine();
      expect(await offered(engine), isEmpty);
      final others = await engine.findings(Shelf.notSure);
      expect(others.map((f) => f.item.id), contains('7'));
      expect(phone.opened, isEmpty);
      await engine.scan().drain<void>();
      expect(await offered(engine), ['2', '1']);
      expect(phone.opened, unorderedEquals(again));
      expect(phone.closer, unorderedEquals([1, 2]));
    });
  }

  test(
    'after an update from 13 those on Kept safe are read to the end',
    () async {
      const weather = 'Pune\n31°\nPartly cloudy\nH:34° L:22°\nFeels like 33°';
      final phone = phoneWith({
        ...some(),
        9: shot(weather, 256, day: 1),
        10: shot('$weather\nMeera\nkal aana', 512, day: 2),
      });
      await (await searched(phone)).finishSearch();
      // Version 13 took both for papers and stopped at the first words.
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await db.rawUpdate(
        "UPDATE images SET words = ?, shelf = 'protected', offered = 0, "
        'second_look = 0 WHERE id IN (9, 10)',
        [weather],
      );
      await db.execute('PRAGMA user_version = 13');
      await db.close();
      phone.opened.clear();

      final engine = phone.engine();
      expect(await offered(engine), ['2', '3', '1']);
      expect(phone.opened, isEmpty);
      await engine.scan().drain<void>();
      expect(await offered(engine), ['9', '2', '3', '1']);
      expect(phone.opened, unorderedEquals([4, 9, 10]));
    },
  );
}
