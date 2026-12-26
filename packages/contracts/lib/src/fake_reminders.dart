import 'reminder_api.dart';
import 'search_notice_api.dart';

/// Pretend reminders. They remember the choice and never show a notice.
class FakeReminders implements ReminderApi, SearchNoticeApi {
  FakeReminders({this.phoneAllows = true});

  /// What the person picks when the system asks to allow notices. Change it
  /// later to act out a visit to system settings.
  bool phoneAllows;

  bool _wanted = false;
  bool _tells = false;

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

  @override
  Future<ReminderStatus> searchNotice() async => switch ((_tells, phoneAllows)) {
        (false, _) => ReminderStatus.off,
        (true, true) => ReminderStatus.on,
        (true, false) => ReminderStatus.blocked,
      };

  @override
  Future<ReminderStatus> tellWhenDone({
    required String channelName,
    required String title,
    required String body,
    required String bodyWithNone,
  }) {
    _tells = true;
    return searchNotice();
  }

  @override
  Future<void> dontTell() async => _tells = false;
}
