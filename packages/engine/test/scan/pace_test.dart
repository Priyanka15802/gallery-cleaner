import 'dart:math';

import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/condition_messages.g.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:engine/src/scan/pace.dart';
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

  Future<int> tickedOn(RealEngine engine) async => (await engine.shelves())
      .fold<int>(0, (sum, shelf) => sum + shelf.tickedCount);

  /// Long enough for the phone to be asked many times.
  Future<void> aWhile() =>
      Future<void>.delayed(const Duration(milliseconds: 150));

  Future<void> untilResting(RealEngine engine) async {
    while (!engine.pace.isRest) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    // The images that were open are finished first.
    await aWhile();
  }

  group('the phone says', () {
    Pace pace({
      int heat = 0,
      int? battery = 80,
      bool pluggedIn = false,
      bool isIphone = false,
    }) => paceFor(
      ConditionFacts(
        heat: heat,
        batteryPercent: battery,
        isPluggedIn: pluggedIn,
      ),
      isIphone: isIphone,
    );

    test('how warm it is, on Android', () {
      expect(
        [for (var heat = 0; heat <= 6; heat++) pace(heat: heat)],
        [
          Pace.full,
          Pace.gentle,
          Pace.gentle,
          Pace.tooHot,
          Pace.tooHot,
          Pace.tooHot,
          Pace.tooHot,
        ],
      );
    });

    test('how warm it is, on an iPhone', () {
      expect(
        [
          for (var heat = 0; heat <= 3; heat++)
            pace(heat: heat, isIphone: true),
        ],
        [Pace.full, Pace.gentle, Pace.tooHot, Pace.tooHot],
      );
    });

    test('how full its battery is', () {
      expect(pace(battery: 15), Pace.full);
      expect(pace(battery: 14), Pace.batteryLow);
      expect(pace(battery: 14, pluggedIn: true), Pace.full);
      expect(pace(battery: 14, heat: 1), Pace.batteryLow);
      expect(pace(battery: 14, heat: 1, pluggedIn: true), Pace.gentle);
      expect(pace(battery: 14, heat: 4, pluggedIn: true), Pace.tooHot);
      expect(pace(battery: null), Pace.full);
    });
  });

  group('a search', () {
    Future<int> mostAtOnce(FakePhone phone) async {
      var open = 0;
      var most = 0;
      phone.beforeOpening = (_) async {
        most = max(most, ++open);
        await Future<void>.delayed(const Duration(milliseconds: 3));
        open--;
      };
      expect((await phone.engine().scan().last).stage, ScanStage.done);
      expect(phone.opened, hasLength(phone.images.length));
      return most;
    }

    test('opens two images at once on a cool phone', () async {
      expect(await mostAtOnce(greetings(20)), 2);
    });

    test('opens one at a time on a warm phone', () async {
      expect(await mostAtOnce(greetings(20)..condition.heat = 1), 1);
    });

    test('takes a break after each image on a warm phone', () async {
      final phone = greetings(10)..condition.heat = 1;
      final work = Stopwatch();
      final all = Stopwatch();
      phone.beforeOpening = (_) async {
        all.start();
        work.start();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        work.stop();
      };
      await phone.engine().scan().drain<void>();
      expect(all.elapsed, greaterThan(work.elapsed * 1.8));
    });

    test('goes on when the phone does not answer', () async {
      expect(await mostAtOnce(greetings(20)..condition.isSilent = true), 2);
    });

    for (final (name, why, begin, end)
        in <(String, ScanRest, _Change, _Change)>[
          ('is hot', ScanRest.phoneIsHot, (c) => c.heat = 3, (c) => c.heat = 2),
          (
            'has a low battery',
            ScanRest.batteryIsLow,
            (c) => c.battery = 14,
            (c) => c.isPluggedIn = true,
          ),
        ]) {
      test('rests while the phone $name, and goes on by itself', () async {
        final phone = greetings(60);
        phone.beforeOpening = (_) async {
          if (phone.opened.length == 20) begin(phone.condition);
        };
        final engine = phone.engine();
        final steps = <ScanProgress>[];
        final search = engine.scan().forEach(steps.add);
        await untilResting(engine);

        final opened = phone.opened.length;
        expect(opened, inInclusiveRange(20, 40));
        expect(steps.first.rest, isNull);
        expect(steps.last.stage, ScanStage.reading);
        expect(steps.last.rest, why);
        expect(steps.last.done, opened);
        expect(await tickedOn(engine), opened, reason: 'all of it is saved');
        await aWhile();
        expect(phone.opened, hasLength(opened));

        end(phone.condition);
        await search;
        expect(steps.last.stage, ScanStage.done);
        expect(steps.last.rest, isNull);
        expect(phone.opened, hasLength(60));
        expect(phone.opened.toSet(), hasLength(60));
        expect(await tickedOn(engine), 60);
        expect(phone.later.states, [SearchState.running, SearchState.over]);
      });
    }

    test('that rests from the start opens nothing', () async {
      final phone = greetings(10)..condition.heat = 5;
      final engine = phone.engine();
      final search = engine.scan().last;
      await untilResting(engine);
      expect(phone.opened, isEmpty);
      phone.condition.heat = 0;
      expect((await search).stage, ScanStage.done);
      expect(phone.opened, hasLength(10));
    });

    test('ends at once when it is stopped while it rests', () async {
      final phone = greetings(10)..condition.heat = 5;
      final engine = phone.engine();
      final search = engine.scan().last;
      await untilResting(engine);
      await engine.cancelScan();
      expect((await search).stage, ScanStage.cancelled);
      expect(phone.opened, isEmpty);
    });

    test('lets its listener leave while it rests', () async {
      final phone = greetings(10)..condition.heat = 5;
      final engine = phone.engine();
      final listener = engine.scan().listen((_) {});
      await untilResting(engine);
      await listener.cancel();
      expect(phone.later.states, [SearchState.running, SearchState.unfinished]);
    });

    test('counts no failed try of the images that come next', () async {
      final phone = greetings(60);
      phone.beforeOpening = (_) async {
        if (phone.opened.length == 20) phone.condition.heat = 3;
      };
      final engine = phone.engine();
      final search = engine.scan().drain<void>();
      await untilResting(engine);
      // What Android would leave behind if it closed the app now.
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${phone.folder.path}/scan.db',
        options: OpenDatabaseOptions(singleInstance: false),
      );
      final tried = await db.query(
        'images',
        where: 'finished = 0 AND tries > 0',
      );
      await db.close();
      expect(tried, isEmpty);
      await engine.cancelScan();
      await search;
    });

    test('without the app rests too, and gives way when asked', () async {
      final phone = greetings(10)..condition.heat = 5;
      final engine = phone.closedEngine();
      final search = engine.finishSearch();
      await untilResting(engine);
      await engine.cancelScan();
      expect(await search, SearchState.unfinished);
      phone.condition.heat = 0;
      expect(await phone.closedEngine().finishSearch(), SearchState.over);
      expect(phone.opened, hasLength(10));
    });
  });

  test('the phone is not asked before every image', () async {
    final condition = FakeCondition();
    final keeper = PaceKeeper(condition, isIphone: false);
    for (var i = 0; i < 100; i++) {
      await keeper.now();
    }
    expect(condition.timesAsked, 1);
  });
}

typedef _Change = void Function(FakeCondition condition);
