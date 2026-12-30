import 'dart:async';

import 'package:contracts/contracts.dart';
import 'package:engine/src/guards/safety_facts.dart';
import 'package:engine/src/guards/safety_messages.g.dart';
import 'package:engine/src/real_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

/// B75: "Tick all" on Take a look takes only images that had the careful look
/// for people. The search leaves it out, so it is done afterwards.
void main() {
  setUpAll(sqfliteFfiInit);

  final face = FaceBox(left: 0.4, top: 0.4, right: 0.45, bottom: 0.45);
  final somebody = CloserLook(faces: <FaceBox>[face]);

  /// A greeting beside many words that nobody knows.
  String greeting(int id) =>
      'Good Morning\nZorblat quintexa fremwick ploverdane grubnash vermilop $id';

  FakeImage card(int id, {int? bytes}) =>
      FakeImage(words: greeting(id), bytes: bytes ?? 1000 + id);

  FakePhone phoneWith(Map<int, FakeImage> images) {
    final phone = FakePhone(images);
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<Map<String, Finding>> takeALook(RealEngine engine) async => {
    for (final f in await engine.findings(Shelf.notSure, limit: 1000))
      f.item.id: f,
  };

  Future<RealEngine> searched(FakePhone phone) async {
    final engine = phone.engine();
    await engine.scan().drain<void>();
    return engine;
  }

  test('the greetings on Take a look get it, the newest first', () async {
    final phone = phoneWith({
      1: card(1),
      2: card(2)..closer = somebody,
      3: card(3),
      4: FakeImage(words: 'Tax Invoice\nTotal Rs 200', bytes: 4),
      5: FakeImage(words: 'Jai Shri Ram', bytes: 5),
      6: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 6),
      7: FakeImage(words: 'Zorblat quintexa fremwick', bytes: 7),
    });
    final engine = await searched(phone);
    expect((await takeALook(engine)).keys, containsAll(['1', '2', '3', '7']));
    expect(phone.closer, [6], reason: 'the search ticks only this one');

    phone.closer.clear();
    final looks = await engine.lookCarefully().toList();
    expect(phone.closer, [3, 2, 1]);
    expect(looks.first.passed, isEmpty);
    expect(looks.first.waiting, 3);
    expect(looks.last.passed, {'1', '3'});
    expect(looks.last.waiting, 0);

    final now = await takeALook(engine);
    expect(now['2']!.confidence, 50, reason: 'where people go');
    expect(now['1']!.confidence, greaterThan(50));
    expect(now['1']!.tickedInAdvance, isFalse);

    // Also after the app was closed, and once is enough.
    final again = await phone.engine().lookCarefully().toList();
    expect(again.single.passed, {'1', '3'});
    expect(phone.closer, hasLength(3));
  });

  test('those that passed stay so after the next search', () async {
    final phone = phoneWith({1: card(1), 2: card(2)});
    final engine = await searched(phone);
    await engine.lookCarefully().drain<void>();
    phone.images[2]!.changedAt = 9;
    phone.images[2]!.closer = somebody;
    await engine.scan().drain<void>();
    final looks = await engine.lookCarefully().toList();
    expect(looks.first.passed, {'1'}, reason: 'the other was changed');
    expect(looks.last.passed, {'1'});
    expect(looks.last.waiting, 0);
  });

  test('one that could not be looked at never passes, and is not asked for '
      'good', () async {
    final phone = phoneWith({1: card(1)..closer = null, 2: card(2)});
    final engine = await searched(phone);
    for (var turn = 0; turn < 5; turn++) {
      final last = await engine.lookCarefully().last;
      expect(last.passed, {'2'});
      expect(last.waiting, 0);
    }
    expect(phone.closer.where((id) => id == 1), hasLength(3));
  });

  test('a changed copy waits for a look at the one that stays', () async {
    FakeImage copy(int bytes, int width) =>
        FakeImage(words: greeting(1), pattern: 5, bytes: bytes, width: width);
    final phone = phoneWith({
      1: copy(900, 1600)..closer = somebody,
      2: copy(300, 800),
      3: card(3),
    });
    final engine = await searched(phone);
    final last = await engine.lookCarefully().last;
    expect(phone.closer, contains(1));
    expect(last.passed, isNot(contains('2')));
    expect(last.passed, contains('3'));
  });

  test('works while a search is running', () async {
    final phone = phoneWith({for (var id = 1; id <= 9; id++) id: card(id)});
    final engine = await searched(phone);
    phone.images[10] = card(10);
    final held = Completer<void>();
    phone.beforeOpening = (_) => held.future;
    final search = engine.scan().drain<void>();
    final last = await engine.lookCarefully().last;
    expect(last.passed, hasLength(9));
    held.complete();
    await search;
    expect((await engine.lookCarefully().last).passed, hasLength(10));
  });

  test('rests when nobody listens, and goes on later', () async {
    final phone = phoneWith({for (var id = 1; id <= 9; id++) id: card(id)});
    final engine = await searched(phone);
    late final StreamSubscription<CarefulLook> one;
    final left = Completer<void>();
    phone.beforeLooking = (id) async {
      if (id == 7 && !left.isCompleted) {
        await one.cancel();
        left.complete();
      }
    };
    one = engine.lookCarefully().listen((_) {});
    await left.future;
    await pumpEventQueue();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(phone.closer, [9, 8, 7]);
    final looks = await engine.lookCarefully().toList();
    expect(looks.first.passed, hasLength(3));
    expect(looks.last.passed, hasLength(9));
  });

  test('two listeners share one look', () async {
    final phone = phoneWith({for (var id = 1; id <= 9; id++) id: card(id)});
    final engine = await searched(phone);
    final both = await Future.wait([
      engine.lookCarefully().last,
      engine.lookCarefully().last,
    ]);
    for (final last in both) {
      expect(last.passed, hasLength(9));
    }
    expect(phone.closer, hasLength(9));
  });

  test('rests while the phone is hot', () async {
    final phone = phoneWith({1: card(1)});
    final engine = await searched(phone);
    phone.condition.heat = 4;
    final last = engine.lookCarefully().last;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(phone.closer, isEmpty);
    phone.condition.heat = 0;
    expect((await last).passed, {'1'});
  });

  test('ends without an error when the data is erased', () async {
    final phone = phoneWith({for (var id = 1; id <= 5; id++) id: card(id)});
    final engine = await searched(phone);
    final held = Completer<void>();
    final begun = Completer<void>();
    phone.beforeLooking = (_) {
      if (!begun.isCompleted) begun.complete();
      return held.future;
    };
    final all = engine.lookCarefully().toList();
    await begun.future;
    await engine.wipeAppData();
    held.complete();
    await all;
    await pumpEventQueue();
    phone.beforeLooking = null;
    expect((await engine.lookCarefully().last).passed, isEmpty);
    await engine.scan().drain<void>();
    expect((await engine.lookCarefully().last).passed, hasLength(5));
  });

  test('ends when the permission was taken back', () async {
    final phone = phoneWith({1: card(1), 2: card(2)});
    final engine = await searched(phone);
    phone.beforeLooking = (_) async {
      phone.granted = false;
      throw PlatformException(code: 'gone');
    };
    final said = <Object>[];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => said.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    expect((await engine.lookCarefully().last).passed, isEmpty);
    phone
      ..granted = true
      ..beforeLooking = null;
    expect((await engine.lookCarefully().last).passed, {'1', '2'});
  });
}
