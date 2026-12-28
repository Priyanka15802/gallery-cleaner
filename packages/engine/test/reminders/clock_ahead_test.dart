// A phone that has been flat, or whose date was set by hand, can write down a
// time that is still to come once its clock is right again. Such a time must
// not keep the notices away until then.
import 'package:contracts/contracts.dart';
import 'package:engine/src/reminders/real_reminders.dart';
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
  });
  tearDown(() => phone.throwAway());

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
  void receive(int count, DateTime at) {
    for (var i = 0; i < count; i++) {
      phone.images[nextId++] = FakeImage(addedAt: at);
    }
  }

  test('reminders turned on while the clock was ahead still come', () async {
    // The phone thinks it is 20 February 2027 when the person turns them on.
    now = DateTime(2027, 2, 20, 9);
    expect(await turnOn(), ReminderStatus.on);

    // The network puts the clock right. Christmas comes with 24 cards.
    receive(24, DateTime(2026, 12, 25, 8));
    for (final day in [26, 27]) {
      now = DateTime(2026, 12, day, 2);
      await reminders().checkToday();
    }
    expect(
      notices.shown,
      hasLength(1),
      reason:
          'the saved time of turning on lies in the future, so not one card '
          'counts as new',
    );
  });

  test(
    'a clean while the clock was ahead does not silence reminders',
    () async {
      now = DateTime(2026, 12, 1, 9);
      await turnOn();
      // A clean on a day when the clock was two months ahead.
      now = DateTime(2027, 2, 3, 20);
      await reminders().cleaned();

      receive(24, DateTime(2026, 12, 25, 8));
      for (final day in [26, 27]) {
        now = DateTime(2026, 12, day, 2);
        await reminders().checkToday();
      }
      expect(notices.shown, hasLength(1));
    },
  );

  test('a notice shown while the clock was ahead holds up no other', () async {
    now = DateTime(2026, 12, 1, 9);
    await turnOn();
    receive(24, DateTime(2027, 1, 26, 8));
    now = DateTime(2027, 1, 27, 2);
    await reminders().checkToday();
    expect(notices.shown, hasLength(1));

    phone.images.clear();
    receive(24, DateTime(2026, 12, 25, 8));
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    expect(notices.shown, hasLength(2));
    now = DateTime(2026, 12, 27, 2);
    await reminders().checkToday();
    expect(notices.shown, hasLength(2));
  });

  test('a new language does not keep a time that is still to come', () async {
    now = DateTime(2027, 2, 20, 9);
    await turnOn();
    now = DateTime(2026, 12, 26, 1);
    await turnOn();
    receive(24, DateTime(2026, 12, 25, 8));
    now = DateTime(2026, 12, 26, 2);
    await reminders().checkToday();
    expect(notices.shown, isEmpty);
  });
}
