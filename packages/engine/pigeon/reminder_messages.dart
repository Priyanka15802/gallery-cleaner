import 'package:pigeon/pigeon.dart';

// Notices after a festival and after a search: what Dart asks of the phone.
// After a change, run: dart run pigeon --input pigeon/reminder_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/reminders/reminder_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/ReminderMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
    swiftOut: 'ios/engine/Sources/engine/ReminderMessages.g.swift',
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
enum NoticeKind {
  /// New images after a festival.
  festival,

  /// A search has finished without the app.
  search,
}

/// A notice for a later day, at a quiet hour that Dart picks. iPhone only.
class PlannedNotice {
  PlannedNotice({
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.title,
    required this.body,
  });

  final int year;
  final int month;
  final int day;
  final int hour;
  final String title;
  final String body;
}

@HostApi()
abstract class ReminderPhoneApi {
  /// Whether the phone starts `festivalCheck` by itself while the app is
  /// closed. True on Android. If not, notices have to be planned ahead.
  bool checksWhileClosed();

  /// Android lets the person switch off each kind on its own.
  @async
  bool noticesAllowed(NoticeKind kind);

  /// Shows the system's question if it still can, then says whether notices
  /// are allowed.
  @async
  bool askToAllowNotices(NoticeKind kind);

  /// Starts or stops the daily check. Starting it twice changes nothing.
  /// Android only.
  void checkEveryDay(bool on);

  /// Shows a notice now, without a sound. It takes the place of the last one of
  /// its kind. Only Android has a use for [channelName].
  @async
  void showNotice(
    NoticeKind kind,
    String channelName,
    String title,
    String body,
  );

  /// Takes a notice away that was shown and that the person has not touched.
  void removeNotice(NoticeKind kind);

  /// Whether the person can see the app now.
  bool isAppOnScreen();

  /// Takes the place of every notice that was planned before. iPhone only.
  @async
  void planNotices(List<PlannedNotice> notices);
}

/// Answered by the daily check itself, not by the app. Android only.
@HostApi()
abstract class FestivalCheckApi {
  /// The check is over, and the phone may stop everything it started for it.
  void finished();
}
