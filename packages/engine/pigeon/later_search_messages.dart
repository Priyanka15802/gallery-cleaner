import 'package:pigeon/pigeon.dart';

// A search that finishes by itself while the phone charges.
// After a change, run: dart run pigeon --input pigeon/later_search_messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'engine',
    dartOut: 'lib/src/scan/later_search_messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/app/shuddhify/engine/LaterSearchMessages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'app.shuddhify.engine',
      includeErrorClass: false,
    ),
    swiftOut: 'ios/engine/Sources/engine/LaterSearchMessages.g.swift',
    swiftOptions: SwiftOptions(includeErrorClass: false),
  ),
)
enum SearchState {
  /// The phone may finish it when the app no longer can.
  running,

  /// It ended early, and nobody stopped it. The phone may go on with it.
  unfinished,

  /// It is done, or the person stopped it. Nothing may run after this.
  over,
}

/// What the open app tells the phone about its search.
@HostApi()
abstract class LaterSearchApi {
  /// Call before the app opens its database. Ends a search that runs without
  /// the app, and answers when that one no longer writes. While the app has
  /// its turn, no other search starts.
  @async
  void takeTurn();

  void searchIs(SearchState state);
}

/// Answered for `finishSearch`, which runs without the app's screens.
@HostApi()
abstract class ClosedSearchApi {
  /// The search no longer writes, and the phone may stop everything it started
  /// for it.
  void ended(SearchState state);
}

/// The phone's word to `finishSearch`.
@FlutterApi()
abstract class ClosedSearchStopApi {
  /// The time is up, or the app has been opened.
  void stop();
}
