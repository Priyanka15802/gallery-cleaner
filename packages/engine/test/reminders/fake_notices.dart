import 'package:engine/src/reminders/reminder_messages.g.dart';

/// The phone's side of notices, in memory.
class FakeNotices extends ReminderPhoneApi {
  FakeNotices({this.isIPhone = false});

  final bool isIPhone;
  bool allowed = true;
  bool checksEveryDay = false;
  final List<({String channel, String title, String body})> shown = [];
  List<PlannedNotice> planned = <PlannedNotice>[];

  @override
  Future<bool> checksWhileClosed() async => !isIPhone;

  @override
  Future<bool> noticesAllowed() async => allowed;

  @override
  Future<bool> askToAllowNotices() async => allowed;

  @override
  Future<void> checkEveryDay(bool on) async => checksEveryDay = on;

  @override
  Future<void> showNotice(
    String channelName,
    String title,
    String body,
  ) async => shown.add((channel: channelName, title: title, body: body));

  @override
  Future<void> planNotices(List<PlannedNotice> notices) async =>
      planned = notices;
}
