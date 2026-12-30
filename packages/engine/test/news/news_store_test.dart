import 'dart:io';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../scan/fake_phone.dart';

const String tips =
    '5 Health Tips for Winter\nDrink warm water through the day\n'
    'Eat seasonal fruits like oranges\nWalk for 30 minutes in the morning sun\n'
    'Sleep for 7 to 8 hours\nKeep your feet warm';
const String joke =
    'Joke of the Day\nTeacher: Why are you late for school?\n'
    'Student: Sir, there was a sign on the road that said School Ahead, Go '
    'Slow.\nSo I went slow.\nLaugh and share with friends';
const String bank =
    'State Co-operative Bank\nDear Customer,\nYour savings account ending '
    '4821 will be frozen if your KYC is not updated.\nPlease visit your home '
    'branch with your documents.\nBranch Manager';
const String yoga = 'Yoga classes\nFor all ages\nJoin today';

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
    1: image(tips, 1, DateTime(2026, 5, 2)),
    2: image(joke, 2, DateTime(2025, 3, 4)),
    3: image(bank, 4, DateTime(2026, 5, 2)),
    // Last week.
    4: image(tips, 8, DateTime(2026, 12, 22)),
    5: image(yoga, 16, DateTime(2026, 5, 2)),
    6: image('Good morning\nHave a nice day', 32, DateTime(2026, 5, 2)),
  };

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    expect((await engine.scan().last).stage, ScanStage.done);
    return engine;
  }

  Future<List<String>> news(RealEngine engine) async => [
    for (final found in await engine.news()) found.item.id,
  ];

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
    final now = await engine.newsSummary();
    return (now.count, now.bytes);
  }

  test('the oldest come first, none is ticked, and each stands in one place '
      'only', () async {
    final phone = phoneWith(some());
    final engine = phone.engine();
    expect(await summary(engine), (0, 0));
    await engine.scan().drain<void>();
    expect(await news(engine), ['2', '1']);
    expect(await summary(engine), (2, 3));
    final found = await engine.news();
    expect(found.any((f) => f.tickedInAdvance), isFalse);
    expect(found.every((f) => f.guards.isEmpty), isTrue);
    expect((await engine.news(offset: 1, limit: 1)).single.item.id, '1');
    final places = await shelves(engine);
    expect(places.keys, isNot(contains('1')));
    expect(places.keys, isNot(contains('2')));
    expect(places['3'], [Shelf.protected]);
    expect(places['4'], hasLength(1));
    // The poster is among the posters, and only there.
    expect(await posters(engine), ['5']);
    expect(places.keys, isNot(contains('5')));
    // Nothing anywhere is ticked that is here.
    for (final shelf in Shelf.values) {
      for (final f in await engine.findings(shelf)) {
        expect(f.tickedInAdvance && ['1', '2'].contains(f.item.id), isFalse);
      }
    }
    // Also after the app was closed.
    expect(await news(phone.engine()), ['2', '1']);
  });

  test('one waits on its shelf for 30 days', () async {
    final phone = phoneWith(some());
    await (await searched(phone)).finishSearch();
    phone.opened.clear();
    phone.today = DateTime(2027, 1, 10);
    final sameDay = phone.engine();
    expect(await news(sameDay), ['2', '1']);
    expect(await shelves(sameDay), contains('4'));
    phone.today = DateTime(2027, 1, 22);
    final later = phone.engine();
    expect(await news(later), ['2', '1', '4']);
    expect(await shelves(later), isNot(contains('4')));
    expect(phone.opened, isEmpty);
  });

  test('keep, the bin and back', () async {
    final engine = await searched(phoneWith(some()));
    await engine.keep(['2']);
    expect(await news(engine), ['1']);
    expect((await shelves(engine))['2'], [Shelf.protected]);
    expect((await engine.moveToBin(['1'])).changedIds, ['1']);
    expect(await summary(engine), (0, 0));
    await engine.restoreFromBin(['1']);
    // The person brought it back, so it is theirs to look at where it was.
    expect(await news(engine), isEmpty);
    final back = (await engine.findings(Shelf.notSure)).where(
      (f) => f.item.id == '1',
    );
    expect(back.single.tickedInAdvance, isFalse);
  });

  test('nothing stands there without the careful look for people', () async {
    final phone = phoneWith(some());
    phone.images[1]!.closer = null;
    final engine = await searched(phone);
    expect(await news(engine), ['2']);
    phone.images[1]!.closer = const CloserLook();
    await engine.scan().drain<void>();
    expect(await news(engine), ['2', '1']);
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
    // As version 18 left them.
    await db.execute('DROP INDEX news');
    await db.execute('ALTER TABLE images DROP COLUMN news_from');
    await db.execute(
      "UPDATE images SET shelf = 'notSure', confidence = 40, reasons = '', "
      "guards = '' WHERE id IN (1, 2)",
    );
    await db.execute('PRAGMA user_version = 18');
    await db.close();
    phone.opened.clear();

    final engine = phone.engine();
    expect(await news(engine), ['2', '1']);
    expect((await shelves(engine)).keys, isNot(contains('1')));
    expect(phone.opened, isEmpty);
  });

  test("erasing the app's data leaves none", () async {
    final phone = phoneWith(some());
    final engine = await searched(phone);
    await engine.wipeAppData();
    expect(await summary(engine), (0, 0));
    expect(File('${phone.folder.path}/scan.db').existsSync(), isTrue);
  });
}
