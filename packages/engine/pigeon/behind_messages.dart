import 'package:pigeon/pigeon.dart';

// A search that goes on behind other apps. Android only.
// After a change, run: dart run pigeon --input pigeon/behind_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/scan/behind_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/BehindMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
  ),
)
@HostApi()
abstract class BehindPhoneApi {
  /// False when the build has no service for it, and when the person does not
  /// let the app work in the background.
  bool goesOnBehind();

  /// The words of the notification. Without them nothing goes on behind.
  void nameSearchBehind(String channelName, String title, String stop);

  /// The search is alive. [total] is 0 while nobody knows how long it takes.
  /// While it [isResting], the phone may sleep.
  void searchIsAt(int done, int total, bool isResting);
}

/// Answered by whoever searches, with or without the app.
@FlutterApi()
abstract class StopButtonApi {
  /// The person has tapped Stop in the notification.
  void stopTapped();
}
