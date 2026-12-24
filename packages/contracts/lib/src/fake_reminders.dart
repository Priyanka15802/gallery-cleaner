import 'reminder_api.dart';

/// Pretend reminders. They remember the choice and never show a notice.
class FakeReminders implements ReminderApi {
  FakeReminders({this.phoneAllows = true});

  /// What the person picks when the system asks to allow notices. Change it
  /// later to act out a visit to system settings.
  bool phoneAllows;

  bool _wanted = false;

  @override
  Future<ReminderStatus> status() async => switch ((_wanted, phoneAllows)) {
        (false, _) => ReminderStatus.off,
        (true, true) => ReminderStatus.on,
        (true, false) => ReminderStatus.blocked,
      };

  @override
  Future<ReminderStatus> turnOn({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  }) {
    _wanted = true;
    return status();
  }

  @override
  Future<void> turnOff() async => _wanted = false;
}
