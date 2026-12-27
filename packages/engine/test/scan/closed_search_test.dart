import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  FakePhone greetings(int count) {
    final phone = FakePhone({
      for (var id = 1; id <= count; id++)
        id: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 1000 + id),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<Set<String>> ticked(RealEngine engine) async => <String>{
    for (final shelf in Shelf.values)
      for (final found in await engine.findings(shelf, limit: 1000))
        if (found.tickedInAdvance) found.item.id,
  };

  /// Stands for the app being closed after the first images.
  Future<void> searchHalf(FakePhone phone) async {
    final engine = phone.engine();
    await for (final now in engine.scan()) {
      if (now.stage == ScanStage.reading && now.done >= 8) break;
    }
  }

  group('the app tells the phone', () {
    test('that a search runs, and that it is done', () async {
      final phone = greetings(20);
      await phone.engine().scan().drain<void>();
      expect(phone.later.states, [SearchState.running, SearchState.over]);
      expect(phone.later.turns, 1);
    });

    test('nothing before the first search', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      await engine.access();
      await engine.shelves();
      expect(phone.later.states, isEmpty);
    });

    test('nothing without permission', () async {
      final phone = greetings(3)..granted = false;
      await phone.engine().scan().drain<void>();
      expect(phone.later.states, isEmpty);
    });

    test('that nothing may run after Stop', () async {
      final phone = greetings(40);
      final engine = phone.engine();
      await for (final now in engine.scan()) {
        if (now.stage == ScanStage.reading) await engine.cancelScan();
      }
      expect(phone.later.states.first, SearchState.running);
      expect(phone.later.states.skip(1), everyElement(SearchState.over));
    });

    test('nothing more when Stop comes before the search has begun', () async {
      final phone = greetings(3);
      final engine = phone.engine();
      final search = engine.scan().drain<void>();
      await Future<void>.value();
      await engine.cancelScan();
      await search;
      expect(phone.later.states.last, SearchState.over);
      expect(phone.opened, isEmpty);
    });

    test('that a search is unfinished when its listener has left', () async {
      final phone = greetings(40);
      await searchHalf(phone);
      expect(phone.later.states, [SearchState.running, SearchState.unfinished]);
    });

    test('that nothing may run after erasing', () async {
      final phone = greetings(40);
      final engine = phone.engine();
      await searchHalf(phone);
      await engine.wipeAppData();
      expect(phone.later.states.last, SearchState.over);
      expect(phone.later.turns, greaterThan(0));
    });

    test('nothing about the earlier of two searches', () async {
      final phone = greetings(40);
      final engine = phone.engine();
      final first = engine.scan().drain<void>();
      await engine.scan().drain<void>();
      await first;
      expect(phone.later.states.last, SearchState.over);
      expect(phone.later.states, isNot(contains(SearchState.unfinished)));
    });
  });

  group('without the app', () {
    test('it reads only what is left, and picks what the app would', () async {
      final phone = greetings(60);
      await searchHalf(phone);
      final before = phone.opened.toSet();
      phone.opened.clear();

      expect(await phone.closedEngine().finishSearch(), SearchState.over);
      expect(phone.opened.toSet().intersection(before), isEmpty);
      expect(before.length + phone.opened.length, 60);

      final other = greetings(60);
      final open = other.engine();
      await open.scan().drain<void>();
      final expected = await ticked(open);
      expect(expected, isNotEmpty);
      expect(await ticked(phone.engine()), expected);
    });

    test('it asks nothing, moves nothing and tells nobody', () async {
      final phone = greetings(20);
      await phone.closedEngine().finishSearch();
      expect(phone.bin.questions, isEmpty);
      expect(phone.bin.inside, isEmpty);
      expect(phone.notices.shown, isEmpty);
      expect(phone.later.states, isEmpty);
      expect(phone.later.turns, 0);
    });

    test(
      'a question about the bin that is still open keeps its note',
      () async {
        final phone = greetings(20);
        final app = phone.engine();
        await app.scan().drain<void>();
        // The app is closed while the phone asks. The person has not answered.
        final asked = Completer<void>();
        phone.bin.whileAsking = () {
          asked.complete();
          return Completer<void>().future;
        };
        unawaited(app.moveToBin(['5']));
        await asked.future;

        await phone.closedEngine().finishSearch();
        phone.bin.inside.add(5);
        expect((await phone.engine().binState()).count, 1);
      },
    );

    test('it stops when asked, and the next one goes on', () async {
      final phone = greetings(60);
      final engine = phone.closedEngine();
      phone.beforeOpening = (_) async {
        if (phone.opened.length == 20) await engine.cancelScan();
      };
      expect(await engine.finishSearch(), SearchState.unfinished);
      expect(phone.opened.length, lessThan(30));
      phone.beforeOpening = null;

      expect(await phone.closedEngine().finishSearch(), SearchState.over);
      expect(phone.opened, hasLength(60));
    });

    test('it does not wait for images that take too long', () async {
      final phone = greetings(60);
      final engine = phone.closedEngine();
      final never = Completer<void>();
      final slow = <int>{};
      phone.beforeOpening = (id) async {
        if (phone.opened.length < 20) return;
        slow.add(id);
        await never.future;
      };
      final clock = Stopwatch()..start();
      final search = engine.finishSearch();
      while (slow.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      clock.reset();
      await engine.cancelScan();
      expect(await search, SearchState.unfinished);
      expect(clock.elapsed, lessThan(const Duration(seconds: 4)));

      // Nothing holds the database, and no image has lost a try.
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
        options: OpenDatabaseOptions(singleInstance: false),
      );
      expect(await db.query('images', where: 'tries > 0'), isEmpty);
      await db.close();

      // An answer that comes after all does no harm.
      phone.beforeOpening = null;
      never.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await phone.closedEngine().finishSearch(), SearchState.over);
      expect(phone.opened.toSet(), hasLength(60));
    });

    test('it has let go of the database when it ends', () async {
      final phone = greetings(10);
      await phone.closedEngine().finishSearch();
      // Throws on a database that is still open elsewhere in this process.
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await db.execute('BEGIN EXCLUSIVE');
      await db.execute('COMMIT');
      await db.close();
    });

    test('it ends for good without permission', () async {
      final phone = greetings(10)..granted = false;
      expect(await phone.closedEngine().finishSearch(), SearchState.over);
      expect(phone.opened, isEmpty);
    });

    test('it tries again later when something went wrong', () async {
      final before = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = before);
      final phone = greetings(10);
      phone.beforeOpening = (_) async => throw StateError('broken');
      expect(await phone.closedEngine().finishSearch(), SearchState.unfinished);
    });

    test('the app waits for it before it opens the database', () async {
      final phone = greetings(60);
      final closed = phone.closedEngine();
      final search = closed.finishSearch();
      phone.later.beforeTurn = () async {
        await closed.cancelScan();
        await search;
      };
      while (phone.opened.length < 10) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await phone.engine().scan().drain<void>();
      expect(await search, SearchState.unfinished);
      expect(phone.opened.toSet(), hasLength(60));
      expect(phone.opened, hasLength(60));
    });
  });
}
