import 'package:engine/src/reminders/reminder_messages.g.dart';

/// The phone's side of notices, in memory.
class FakeNotices extends ReminderPhoneApi {
  FakeNotices({this.isIPhone = false});

  final bool isIPhone;
  bool allowed = true;
  bool checksEveryDay = false;
  final List<({NoticeKind kind, String channel, String title, String body})>
  shown = [];

  /// How often the phone was told to ask the person.
  int asked = 0;

  /// What the person answers, and what happens meanwhile. Null when the phone no
  /// longer asks.
  bool? answer;
  Future<void> Function()? whileAsking;

  bool isOnScreen = false;
  final List<NoticeKind> removed = <NoticeKind>[];
  List<PlannedNotice> planned = <PlannedNotice>[];

  @override
  Future<bool> checksWhileClosed() async => !isIPhone;

  @override
  Future<bool> noticesAllowed(NoticeKind kind) async => allowed;

  @override
  Future<bool> askToAllowNotices(NoticeKind kind) async {
    asked++;
    await whileAsking?.call();
    return allowed = answer ?? allowed;
  }

  @override
  Future<void> checkEveryDay(bool on) async => checksEveryDay = on;

  @override
  Future<void> showNotice(
    NoticeKind kind,
    String channelName,
    String title,
    String body,
  ) async =>
      shown.add((kind: kind, channel: channelName, title: title, body: body));

  @override
  Future<void> removeNotice(NoticeKind kind) async => removed.add(kind);

  @override
  Future<bool> isAppOnScreen() async => isOnScreen;

  @override
  Future<void> planNotices(List<PlannedNotice> notices) async =>
      planned = notices;
}
