import 'package:contracts/contracts.dart';
import 'package:engine/src/bin/bin_messages.g.dart';
import 'package:engine/src/reminders/real_reminders.dart';
import 'package:engine/src/reminders/reminder_notes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../rules/read_rule_book.dart';
import '../scan/fake_phone.dart';
import 'fake_notices.dart';

void main() {
  late FakePhone phone;
  late FakeNotices notices;
  late DateTime now;
  var nextId = 1;

  setUp(() {
    phone = FakePhone(<int, FakeImage>{});
    notices = FakeNotices();
    now = DateTime(2026, 12, 20, 9);
  });
  tearDown(() => phone.throwAway());

  /// A new one each time, like the daily check, which shares only the files.
  RealReminders reminders() => RealReminders(
    phone: phone,
    notices: notices,
    loadRules: () async => readRuleBook(),
    now: () => now,
  );
  Future<ReminderStatus> turnOn() => reminders().turnOn(
    channelName: 'Festival reminders',
    title: 'After the festival',
    body: '{count} new images',
    bodyWithoutCount: 'Have a look',
  );
  void receive(int count, DateTime at, {String folder = whatsapp}) {
    for (var i = 0; i < count; i++) {
      phone.images[nextId++] = FakeImage(folder: folder, addedAt: at);
    }
  }

  test('nothing happens until the person turns it on', () async {
    receive(50, DateTime(2026, 12, 25));
    now = DateTime(2026, 12, 26, 2);
    expect(await reminders().status(), ReminderStatus.off);
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
    expect(notices.checksEveryDay, isFalse);
  });

  test('one notice after a festival, with the count', () async {
    receive(30, DateTime(2026, 12, 19));
    expect(await turnOn(), ReminderStatus.on);
    expect(notices.checksEveryDay, isTrue);
    receive(24, DateTime(2026, 12, 25, 8));
    receive(9, DateTime(2026, 12, 25, 9), folder: 'DCIM/Camera/');
    receive(9, DateTime(2026, 12, 25, 9), folder: '${whatsapp}Sent/');
    now = DateTime(2026, 12, 25, 23);
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    now = DateTime(2026, 12, 27, 2);
    await reminders().checkToday();
    expect(notices.shown.single.body, '24 new images');
    expect(notices.shown.single.channel, 'Festival reminders');
  });

  test('silent when little came in', () async {
    await turnOn();
    receive(RealReminders.fewest - 1, DateTime(2026, 12, 25));
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
    // The rest arrive a day later.
    receive(1, DateTime(2026, 12, 26, 12));
    now = DateTime(2026, 12, 27, 2);
    await reminders().checkToday();
    expect(notices.shown, hasLength(1));
  });

  test('counts from the last clean', () async {
    await turnOn();
    receive(40, DateTime(2026, 12, 24));
    now = DateTime(2026, 12, 25, 9);
    await reminders().cleaned();
    receive(21, DateTime(2026, 12, 25, 10));
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    expect(notices.shown.single.body, '21 new images');
  });

  test('what the person has just looked through is not new (B82)', () async {
    await turnOn();
    receive(40, DateTime(2026, 12, 25, 10));
    now = DateTime(2026, 12, 25, 19);
    await reminders().searchDone(() async => 40);
    now = DateTime(2026, 12, 26, 9);
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
    receive(20, DateTime(2026, 12, 26, 12));
    now = DateTime(2026, 12, 27, 9);
    await reminders().checkToday();
    expect(notices.shown.single.body, '20 new images');
  });

  test('a clean after the search counts, and so does the reverse', () async {
    await turnOn();
    now = DateTime(2026, 12, 25, 8);
    await reminders().cleaned();
    receive(30, DateTime(2026, 12, 25, 9));
    now = DateTime(2026, 12, 25, 10);
    await reminders().searchDone(() async => 30);
    receive(21, DateTime(2026, 12, 25, 11));
    now = DateTime(2026, 12, 25, 12);
    await reminders().cleaned();
    receive(22, DateTime(2026, 12, 25, 13));
    now = DateTime(2026, 12, 26, 9);
    await reminders().checkToday();
    expect(notices.shown.single.body, '22 new images');
  });

  test(
    'images from before the last notice are no reason for another',
    () async {
      await turnOn();
      receive(40, DateTime(2026, 12, 25));
      now = DateTime(2026, 12, 26, 2);
      await reminders().checkToday();
      receive(5, DateTime(2027, 1, 1));
      now = DateTime(2027, 1, 2, 2);
      await reminders().checkToday();
      expect(notices.shown, hasLength(1));
      receive(20, DateTime(2027, 1, 2, 9));
      now = DateTime(2027, 1, 3, 2);
      await reminders().checkToday();
      expect(notices.shown.last.body, '65 new images');
    },
  );

  test('moving images to the bin is a clean, saying no is not', () async {
    final notes = ReminderNotes(phone.privateFolder);
    receive(2, DateTime(2026, 12, 19));
    final ids = phone.images.keys.map((id) => '$id').toList();
    phone.bin.answers.add(BinAnswer.no);
    await phone.engine().moveToBin(ids);
    expect(await notes.lastClean(), isNull);
    await phone.engine().moveToBin(ids);
    expect(await notes.lastClean(), isNotNull);
  });

  test('no notice when notices or photos are not allowed', () async {
    notices.allowed = false;
    expect(await turnOn(), ReminderStatus.blocked);
    receive(40, DateTime(2026, 12, 25));
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    notices.allowed = true;
    expect(await reminders().status(), ReminderStatus.on);
    phone.granted = false;
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
  });

  test('new words are used, and the count goes on', () async {
    await turnOn();
    receive(20, DateTime(2026, 12, 25));
    now = DateTime(2026, 12, 25, 12);
    await reminders().turnOn(
      channelName: 'त्योहार',
      title: 'त्योहार के बाद',
      body: '{count} नई तस्वीरें',
      bodyWithoutCount: 'देख लीजिए',
    );
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    expect(notices.shown.single.body, '20 नई तस्वीरें');
  });

  test('turning off stops it, and so does erasing the data', () async {
    await turnOn();
    await reminders().turnOff();
    expect(notices.checksEveryDay, isFalse);
    expect(await reminders().status(), ReminderStatus.off);

    await turnOn();
    await reminders().cleaned();
    await phone.engine().wipeAppData();
    expect(await reminders().status(), ReminderStatus.off);
    expect(
      phone.folder.listSync().where((f) => f.path.endsWith('.json')),
      isEmpty,
    );
  });

  group('iPhone', () {
    setUp(() => notices = FakeNotices(isIPhone: true));

    List<String> days() => <String>[
      for (final n in notices.planned) '${n.year}-${n.month}-${n.day}',
    ];

    test('plans a year of quiet notices without a count', () async {
      await turnOn();
      expect(days().take(2), <String>['2026-12-26', '2027-1-2']);
      // An iPhone keeps at most 64.
      expect(notices.planned.length, inInclusiveRange(10, 24));
      expect(notices.planned.every((n) => n.hour == 10), isTrue);
      expect(notices.planned.first.body, 'Have a look');
      expect(notices.checksEveryDay, isFalse);
    });

    test('a new plan does not repeat a festival', () async {
      await turnOn();
      now = DateTime(2026, 12, 26, 11);
      await reminders().status();
      expect(days().first, '2027-1-2');
    });

    test('turning off takes the planned notices back', () async {
      await turnOn();
      await reminders().turnOff();
      expect(notices.planned, isEmpty);
      await turnOn();
      expect(days().first, '2026-12-26');
    });
  });
}
