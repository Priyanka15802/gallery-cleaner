import 'package:contracts/contracts.dart';
import 'package:engine/src/real_engine.dart';
import 'package:engine/src/scan/behind_messages.g.dart';
import 'package:engine/src/scan/later_search_messages.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_phone.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  FakePhone greetings(int count) {
    final phone = FakePhone({
      for (var id = 1; id <= count; id++)
        id: FakeImage(words: 'Good Morning\nHave a nice day', bytes: 1000 + id),
    });
    addTearDown(phone.throwAway);
    return phone;
  }

  Future<void> name(RealEngine engine) => engine.nameSearchBehind(
    channelName: 'Search',
    title: 'Looking for forwards',
    stop: 'Stop',
  );

  Future<void> tapStop() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(
        'dev.flutter.pigeon.engine.StopButtonApi.stopTapped',
        StopButtonApi.pigeonChannelCodec.encodeMessage(null),
        (_) {},
      );

  Future<void> tellWhenDone(FakePhone phone) => phone.reminders.tellWhenDone(
    channelName: 'Done',
    title: 'Done',
    body: '{count}',
    bodyWithNone: 'None',
  );

  test('the phone hears how far a search is, once it has words', () async {
    final phone = greetings(40);
    final engine = phone.engine();
    await name(engine);
    expect(phone.behind.words, ['Search', 'Looking for forwards', 'Stop']);
    await engine.scan().drain<void>();
    expect(phone.behind.shown.first.total, 0, reason: 'It still lists.');
    expect(phone.behind.shown.last, (done: 40, total: 40, isResting: false));
  });

  test('the words count from the call on', () async {
    final phone = greetings(10);
    final engine = phone.engine();
    final named = name(engine);
    await engine.scan().drain<void>();
    await named;
    expect(phone.behind.shown, isNotEmpty);
  });

  test('without words the phone hears nothing', () async {
    final phone = greetings(10);
    await phone.engine().scan().drain<void>();
    expect(phone.behind.shown, isEmpty);
  });

  test('the phone may sleep while the search rests', () async {
    final phone = greetings(40)..condition.battery = 5;
    final engine = phone.engine();
    await name(engine);
    await for (final now in engine.scan()) {
      if (now.rest != null) phone.condition.battery = 100;
    }
    expect(phone.behind.shown.map((s) => s.isResting), contains(true));
    expect(phone.behind.shown.last.isResting, isFalse);
  });

  test('a phone that does not answer does not end the search', () async {
    final phone = greetings(10)..behind.isSilent = true;
    final engine = phone.engine();
    await name(engine);
    expect((await engine.scan().last).stage, ScanStage.done);
  });

  test('Stop in the notification is Stop in the app', () async {
    final phone = greetings(60);
    final engine = phone.engine();
    await name(engine);
    ScanProgress? last;
    await for (final now in engine.scan()) {
      if (last == null) await tellWhenDone(phone);
      last = now;
      if (now.stage == ScanStage.reading) await tapStop();
    }
    expect(last!.stage, ScanStage.cancelled);
    expect(phone.later.states.last, SearchState.over);
    expect(phone.opened.length, lessThan(60));
    expect(await phone.reminders.searchNotice(), ReminderStatus.off);
    expect(phone.notices.shown, isEmpty);
  });

  test('Stop also ends a search without the app for good', () async {
    final phone = greetings(60);
    await for (final now in phone.engine().scan()) {
      if (now.stage == ScanStage.listing) await tellWhenDone(phone);
      if (now.stage == ScanStage.reading && now.done >= 8) break;
    }
    final closed = phone.closedEngine()..listenToStopButton();
    phone.opened.clear();
    phone.beforeOpening = (_) async {
      if (phone.opened.length == 10) await tapStop();
    };
    expect(await closed.finishSearch(), SearchState.over);
    expect(phone.opened.length, lessThan(20));
    expect(phone.behind.shown, isNotEmpty);
    expect(await phone.reminders.searchNotice(), ReminderStatus.off);

    // The app hears of it once, and then goes on when the person wants to.
    phone.beforeOpening = null;
    phone.opened.clear();
    final app = phone.engine();
    expect((await app.scan().toList()).single.stage, ScanStage.cancelled);
    expect(phone.opened, isEmpty);
    expect((await app.scan().last).stage, ScanStage.done);
  });

  test('an iPhone says no and shows nothing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final phone = greetings(3);
    final engine = phone.engine();
    expect(await engine.goesOnBehind(), isFalse);
    await name(engine);
    expect(phone.behind.words, isEmpty);
  });

  test('the build and the person decide whether it can go on', () async {
    final phone = greetings(3);
    expect(await phone.engine().goesOnBehind(), isTrue);
    phone.behind.isPossible = false;
    expect(await phone.engine().goesOnBehind(), isFalse);
  });
}
