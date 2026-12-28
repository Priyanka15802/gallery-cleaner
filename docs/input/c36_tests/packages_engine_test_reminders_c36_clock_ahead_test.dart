// C36, finding 2 in docs/input/review_engine_code.md. Copy to
// packages/engine/test/reminders/c36_clock_ahead_test.dart and run with
// `flutter test test/reminders/c36_clock_ahead_test.dart` in packages/engine.
//
// The daily check counts the images that came after the last clean, or after
// reminders were turned on. Both times are written down with the phone's
// clock. When that clock was ahead at that moment (a phone that has been flat,
// a date set by hand) and is put right later, the saved time lies in the
// future, nothing ever counts as new, and no festival notice comes until the
// clock reaches it again.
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
}
