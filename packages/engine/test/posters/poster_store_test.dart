import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

const String yoga = 'Yoga classes\nFor all ages\nJoin today';
const String sale = 'Mega sale\nFlat 50% off\nShop now\nCall 90000 12345';
const String fees =
    'Rhythm Studio\nDance classes\nFee receipt\nReceived Rs 2,000';

void main() {
  setUpAll(sqfliteFfiInit);

  FakeImage image(String words, int bytes, DateTime day, {String? content}) =>
      FakeImage(words: words, bytes: bytes, addedAt: day, content: content);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Map<int, FakeImage> some() => {
    1: image(yoga, 1, DateTime(2026, 5, 2)),
    // A price and a phone number: without a place of its own it is held back.
    2: image(sale, 2, DateTime(2025, 3, 4)),
    3: image(fees, 4, DateTime(2026, 5, 2)),
    // Last week, and one whose day is still to come.
    4: image(yoga, 8, DateTime(2026, 12, 22)),
    5: image('$yoga\n9 January, 7 am', 16, DateTime(2026, 11, 20)),
    6: image('Good morning\nHave a nice day', 32, DateTime(2026, 5, 2)),
  };

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    expect((await engine.scan().last).stage, ScanStage.done);
    return engine;
  }

  Future<List<String>> posters(RealEngine engine) async => [
    for (final found in await engine.posters()) found.item.id,
  ];

  Future<Map<String, List<Shelf>>> shelves(RealEngine engine) async {
    final places = <String, List<Shelf>>{};
    for (final shelf in Shelf.values) {
      for (final f in await engine.findings(shelf)) {
        places.putIfAbsent(f.item.id, () => []).add(shelf);
      }
    }
    return places;
  }

  Future<(int, int)> summary(RealEngine engine) async {
    final now = await engine.posterSummary();
    return (now.count, now.bytes);
  }

  test('the oldest come first, none is ticked, and each stands in one place '
      'only', () async {
    final phone = phoneWith(some());
    final engine = phone.engine();
    expect(await summary(engine), (0, 0));
    await engine.scan().drain<void>();
    expect(await posters(engine), ['2', '1']);
    expect(await summary(engine), (2, 3));
    final found = await engine.posters();
    expect(found.any((f) => f.tickedInAdvance), isFalse);
    expect(found.every((f) => f.guards.isEmpty), isTrue);
    expect((await engine.posters(offset: 1, limit: 1)).single.item.id, '1');
    final places = await shelves(engine);
    expect(places.keys, isNot(contains('1')));
    expect(places.keys, isNot(contains('2')));
    expect(places['3'], [Shelf.protected]);
    expect(places['4'], hasLength(1));
    expect(places['5'], hasLength(1));
    // Also after the app was closed.
    expect(await posters(phone.engine()), ['2', '1']);
  });

  test('one waits on its shelf until its day has passed', () async {
    final phone = phoneWith(some());
    await (await searched(phone)).finishSearch();
    phone.opened.clear();
    phone.today = DateTime(2027, 1, 9, 20);
    final sameDay = phone.engine();
    expect(await posters(sameDay), ['2', '1']);
    expect(await shelves(sameDay), contains('5'));
    phone.today = DateTime(2027, 1, 22);
    final later = phone.engine();
    expect(await posters(later), ['2', '1', '5', '4']);
    expect(await shelves(later), isNot(contains('5')));
    expect(phone.opened, isEmpty);
  });

  test('a search also lets them go', () async {
    final phone = phoneWith(some());
    final engine = await searched(phone);
    phone.today = DateTime(2027, 1, 22);
    await engine.scan().drain<void>();
    expect(await posters(engine), ['2', '1', '5', '4']);
    expect(await shelves(engine), isNot(contains('5')));
  });

  test('keep, the bin and back', () async {
    final engine = await searched(phoneWith(some()));
    await engine.keep(['2']);
    expect(await posters(engine), ['1']);
    expect((await shelves(engine))['2'], [Shelf.protected]);
    expect((await engine.moveToBin(['1'])).changedIds, ['1']);
    expect(await summary(engine), (0, 0));
    await engine.restoreFromBin(['1']);
    expect(await posters(engine), ['1']);
  });

  test('nothing stands there without the careful look for people', () async {
    final phone = phoneWith(some());
    phone.images[1]!.closer = null;
    final engine = await searched(phone);
    expect(await posters(engine), ['2']);
    phone.images[1]!.closer = const CloserLook();
    await engine.scan().drain<void>();
    expect(await posters(engine), ['2', '1']);
  });

  test('copies stay on their own shelf', () async {
    final engine = await searched(
      phoneWith({
        1: image(yoga, 5, DateTime(2026, 5, 2), content: 'same'),
        2: image(yoga, 5, DateTime(2026, 5, 3), content: 'same'),
      }),
    );
    expect(await engine.findings(Shelf.copies), hasLength(2));
    expect(await posters(engine), isEmpty);
  });

  test('the words of a paper are never saved', () async {
    final phone = phoneWith(some());
    await (await searched(phone)).finishSearch();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    final rows = await db.query('images', columns: ['id', 'words']);
    await db.close();
    expect(
      {for (final r in rows) r['id']: r['words'] != null},
      {
        '1': true, '2': true, '3': false, '4': true, '5': true, '6': true, //
      },
    );
  });

  test('after an update they are found, and nothing is opened again', () async {
    final phone = phoneWith(some());
    await (await searched(phone)).finishSearch();
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      '${phone.folder.path}/scan.db',
    );
    // As version 16 left them: the sale was a paper without words.
    await db.execute('DROP INDEX posters');
    await db.execute('ALTER TABLE images DROP COLUMN poster_from');
    await db.execute(
      "UPDATE images SET shelf = 'notSure', confidence = 40, reasons = '', "
      "guards = '' WHERE id = 1",
    );
    await db.execute(
      "UPDATE images SET words = NULL, shelf = 'protected', guards = 'bill', "
      "reasons = '', confidence = 95, "
      'safety = (SELECT safety FROM images WHERE id = 3) WHERE id = 2',
    );
    await db.execute('PRAGMA user_version = 16');
    await db.close();
    phone.opened.clear();

    final engine = phone.engine();
    expect(await posters(engine), ['1']);
    expect((await shelves(engine))['2'], [Shelf.protected]);
    expect(phone.opened, isEmpty);
    await engine.scan().drain<void>();
    expect(phone.opened, isEmpty);
    // It was a paper for the old version, so its words are not known.
    expect(await posters(engine), ['1']);
    expect((await shelves(engine))['2'], [Shelf.protected]);
  });

  test('erasing the app\'s data leaves none', () async {
    final phone = phoneWith(some());
    final engine = await searched(phone);
    await engine.wipeAppData();
    expect(await summary(engine), (0, 0));
    expect(File('${phone.folder.path}/scan.db').existsSync(), isTrue);
  });
}
