import 'reminder_api.dart';

/// One notice when a search that goes on without the app has finished. It comes
/// only when the person has tapped "Tell me when it's done", once for that
/// search, and not while the app is open. The same object is also the
/// `ReminderApi`. Track A implements it, Track B calls it, for everyone.
abstract interface class SearchNoticeApi {
  /// Whether a notice is waiting for the search to finish.
  Future<ReminderStatus> searchNotice();

  /// Asks the person to allow notices if the phone can still ask, then returns
  /// the answer.
  ///
  /// The engine shows these words while the app is closed. `{count}` in [body]
  /// becomes the number of images that are picked and still in the gallery.
  /// With none picked it shows [bodyWithNone].
  Future<ReminderStatus> tellWhenDone({
    /// What Android calls this kind of notice in its settings.
    required String channelName,
    required String title,
    required String body,
    required String bodyWithNone,
  });

  /// `EngineApi.wipeAppData` does this too.
  Future<void> dontTell();
}
