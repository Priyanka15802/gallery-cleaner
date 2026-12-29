import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';
import 'old_database.dart';

const String morning = 'Good Morning\nHave a nice day';

/// A photo of people is never ticked. The quick look at every image can miss
/// them, so a careful one comes before each tick.
void main() {
  setUpAll(sqfliteFfiInit);

  final face = FaceBox(left: 0.4, top: 0.4, right: 0.45, bottom: 0.45);
  final somebody = CloserLook(faces: <FaceBox>[face]);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<Map<String, Finding>> found(RealEngine engine) async => {
    for (final shelf in Shelf.values)
      for (final finding in await engine.findings(shelf, limit: 10000))
        finding.item.id: finding,
  };

  Future<Set<String>> ticked(RealEngine engine) async => {
    for (final finding in (await found(engine)).values)
      if (finding.tickedInAdvance) finding.item.id,
  };

  test('only images that are about to be ticked get it', () async {
    final phone = phoneWith({
      1: FakeImage(words: morning, bytes: 1),
      2: FakeImage(words: 'Tax Invoice\nTotal Rs 200', bytes: 2),
      3: FakeImage(words: 'Jai Shri Ram', bytes: 3),
      4: FakeImage(words: '', bytes: 4),
      5: FakeImage(words: morning, bytes: 5)..closer = somebody,
      6: FakeImage(words: morning, bytes: 6)..isFavourite = true,
    });
    final engine = phone.engine();
    final end = await engine.scan().last;
    expect(phone.closer..sort(), [1, 5]);
    expect(await ticked(engine), {'1'});
    expect((await found(engine))['5']!.shelf, Shelf.notSure);
    expect(end.foundCount, 1);

    await engine.scan().drain<void>();
    expect(phone.closer, hasLength(2), reason: 'once is enough');
  });

  test('one look serves all equal files', () async {
    final phone = phoneWith({
      for (var id = 1; id <= 9; id++)
        id: FakeImage(words: '', content: 'same', bytes: 7),
      for (var id = 11; id <= 19; id++)
        id: FakeImage(words: '', content: 'people', bytes: 8)
          ..closer = somebody,
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    // Those that are open at the same moment may each get one.
    expect(phone.closer.length, lessThan(18));
    final ids = (await ticked(engine)).map(int.parse);
    expect(ids, hasLength(8));
    expect(ids.every((id) => id < 10), isTrue);
  });

  test('a changed copy gets its own', () async {
    final phone = phoneWith({
      1: FakeImage(
        words: 'sky and the sea',
        pattern: 5,
        bytes: 900,
        width: 1600,
      ),
      2: FakeImage(
        words: 'sky and the sea',
        pattern: 5,
        bytes: 300,
        width: 800,
      ),
      3: FakeImage(words: 'sky and the sea', pattern: 5, bytes: 200, width: 700)
        ..closer = somebody,
    });
    final engine = phone.engine();
    await engine.scan().drain<void>();
    expect(phone.closer.toSet(), containsAll(<int>{2, 3}));
    expect(await ticked(engine), isEmpty, reason: 'they are on every copy');
    // Also when the copy that showed them has gone.
    phone.images.remove(3);
    await phone.engine().scan().drain<void>();
    expect(await ticked(phone.engine()), isEmpty);
  });

  group('the copy that stays', () {
    FakePhone copies({CloserLook? best = const CloserLook()}) => phoneWith({
      1: FakeImage(words: 'sky and sea', pattern: 5, bytes: 900, width: 1600)
        ..closer = best,
      2: FakeImage(words: 'sky and sea', pattern: 5, bytes: 300, width: 800),
    });

    test('is looked at before a changed copy is ticked', () async {
      final phone = copies();
      final engine = phone.engine();
      final end = await engine.scan().last;
      expect(phone.closer..sort(), [1, 2]);
      expect(await ticked(engine), {'2'});
      expect(end.done, end.total);
    });

    test('holds back the others when it shows people', () async {
      final phone = copies(best: somebody);
      final engine = phone.engine();
      await engine.scan().drain<void>();
      expect(await ticked(engine), isEmpty);
      // The person moves it, and the smaller copy is alone.
      phone.images.remove(1);
      await engine.scan().drain<void>();
      expect(await ticked(engine), isEmpty);
    });

    test('holds back the others when the look does not work', () async {
      final phone = copies(best: null);
      ScanProgress? end;
      for (var scan = 0; scan < 5; scan++) {
        end = await phone.engine().scan().last;
      }
      expect(await ticked(phone.engine()), isEmpty);
      expect(phone.closer.length, lessThan(6), reason: 'it gives up');
      expect(end!.done, end.total);
    });

    test('is not looked at when nothing depends on it', () async {
      final phone = phoneWith({
        1: FakeImage(words: 'Total Rs 200\nTax Invoice', pattern: 5, bytes: 9),
        2: FakeImage(words: 'Total Rs 200\nTax Invoice', pattern: 5, bytes: 8),
      });
      await phone.engine().scan().drain<void>();
      expect(phone.closer, isEmpty);
    });
  });

  test(
    'when it does not work there is no tick, and it is tried again',
    () async {
      final phone = phoneWith({1: FakeImage(words: morning)..closer = null});
      final engine = phone.engine();
      final end = await engine.scan().last;
      expect(end.stage, ScanStage.done);
      expect(await ticked(engine), isEmpty);
      expect((await found(engine))['1']!.shelf, Shelf.goodMorning);

      phone.images[1]!.closer = const CloserLook();
      await phone.engine().scan().drain<void>();
      expect(await ticked(phone.engine()), {'1'});
      expect(phone.opened, [1], reason: 'the words are known already');
    },
  );

  test('a broken image does not hold up every later scan', () async {
    final phone = phoneWith({1: FakeImage(words: morning)..closer = null});
    for (var scan = 0; scan < 5; scan++) {
      await phone.engine().scan().drain<void>();
    }
    expect(phone.closer.length, lessThan(5));
  });

  group('after the update', () {
    /// Puts back the database that the version before A29 left.
    Future<void> makeOld(FakePhone phone) async {
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await forgetArrivals(db);
      await db.execute('DROP INDEX waiting');
      await forgetScreenshots(db);
      await db.execute('ALTER TABLE images DROP COLUMN second_look');
      await db.rawUpdate(
        "UPDATE images SET safety = json_remove(safety, '\$.twice', '\$.person')",
      );
      // The first look saw a small face on number 3, and it was ticked.
      await db.rawUpdate(
        "UPDATE images SET shelf = 'goodMorning', confidence = 95, ticked = 1, "
        "safety = json_set(safety, '\$.faces', json('[[0.4,0.4,0.5,0.5]]')) "
        "WHERE id = '3'",
      );
      await db.execute('PRAGMA user_version = 4');
      await db.close();
    }

    late FakePhone phone;
    setUp(() async {
      phone = phoneWith({
        1: FakeImage(words: morning, bytes: 1),
        2: FakeImage(words: morning, bytes: 2),
        3: FakeImage(words: morning, bytes: 3),
        4: FakeImage(words: 'Tax Invoice\nTotal Rs 200', bytes: 4),
      });
      final before = phone.engine();
      await before.scan().drain<void>();
      expect(await ticked(before), {'1', '2', '3'});
      await before.finishSearch();
      await makeOld(phone);
      phone.opened.clear();
      phone.closer.clear();
      phone.images[2]!.closer = somebody;
    });

    test('no old tick stays, even before the next search', () async {
      final engine = phone.engine();
      expect(await ticked(engine), isEmpty);
      final all = await found(engine);
      expect(all['3']!.shelf, Shelf.notSure);
      expect(all['1']!.shelf, Shelf.goodMorning);
      expect(all['4']!.shelf, Shelf.protected);
      final counts = await engine.shelves();
      expect(counts.every((s) => s.tickedCount == 0), isTrue);
    });

    test('it rests on a hot phone too', () async {
      phone.condition.heat = 3;
      final engine = phone.engine();
      ScanProgress? last;
      final search = engine.scan().forEach((now) => last = now);
      while (last?.rest == null) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(last!.rest, ScanRest.phoneIsHot);
      expect(phone.closer, isEmpty);
      phone.condition.heat = 0;
      await search;
      expect((last!.stage, last!.rest), (ScanStage.done, null));
      expect(phone.closer.toSet(), {1, 2});
    });

    test('the search only looks closer and opens nothing again', () async {
      final engine = phone.engine();
      final end = await engine.scan().last;
      // But a paper from a chat, because it may be a poster.
      expect(phone.opened, [4]);
      expect(phone.closer.toSet(), {1, 2});
      expect(await ticked(engine), {'1'});
      expect(end.done, end.total);
    });

    test('a tick that better rules would not give is gone at once', () async {
      const message = 'Good morning beta. Reached home, call me tomorrow.';
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 1),
        2: FakeImage(words: message, bytes: 2),
      });
      final before = phone.engine();
      await before.scan().drain<void>();
      await before.finishSearch();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await db.rawUpdate(
        "UPDATE images SET shelf = 'goodMorning', confidence = 95, ticked = 1 "
        "WHERE id = '2'",
      );
      await forgetArrivals(db);
      await forgetScreenshots(db);
      await db.execute('PRAGMA user_version = 5');
      await db.close();
      phone.opened.clear();
      phone.closer.clear();

      final engine = phone.engine();
      // The look before version 8 missed small heads, so it is done again.
      expect(await ticked(engine), isEmpty);
      expect((await found(engine))['2']!.shelf, Shelf.notSure);
      await engine.scan().drain<void>();
      expect(await ticked(engine), {'1'});
      expect(phone.opened, isEmpty);
      expect(phone.closer, [1]);
    });

    test('better words alone leave the other ticks as they are', () async {
      const message = 'शुभ सकाळ ताई. काल आईला ताप होता, आता बरं वाटतंय.';
      final phone = phoneWith({
        1: FakeImage(words: morning, bytes: 1),
        2: FakeImage(words: message, bytes: 2),
        3: FakeImage(words: 'Tax Invoice\nTotal Rs 200', bytes: 3),
      });
      final before = phone.engine();
      await before.scan().drain<void>();
      await before.finishSearch();
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
      );
      await db.rawUpdate(
        "UPDATE images SET shelf = 'goodMorning', confidence = 95, ticked = 1 "
        "WHERE id = '2'",
      );
      await forgetArrivals(db);
      await db.execute('PRAGMA user_version = 9');
      await db.close();
      phone.opened.clear();
      phone.closer.clear();

      final engine = phone.engine();
      expect(await ticked(engine), {'1'});
      final all = await found(engine);
      expect(all['2']!.shelf, Shelf.notSure);
      expect(all['3']!.shelf, Shelf.protected);
      expect(phone.opened, isEmpty);
      expect(phone.closer, isEmpty);
    });
  });
}
