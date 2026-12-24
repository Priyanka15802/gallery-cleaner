enum ReminderStatus {
  off,
  on,

  /// The person wants reminders, but the phone does not let this app show
  /// notices. Send the person to system settings.
  blocked,
}

/// A quiet notice after a festival, when many new images have arrived. At most
/// one for each festival and two in a month. Track A implements it, Track B
/// calls it, and only for people who have Pro.
abstract interface class ReminderApi {
  Future<ReminderStatus> status();

  /// Asks the person to allow notices if the phone can still ask, then returns
  /// the answer.
  ///
  /// The engine shows these words while the app is closed, so call this again
  /// when the language changes. `{count}` in [body] becomes the number of
  /// images that came in on chat apps since the last clean. An iPhone does not
  /// count while the app is closed, so it shows [bodyWithoutCount].
  Future<ReminderStatus> turnOn({
    /// What Android calls this kind of notice in its settings.
    required String channelName,
    required String title,
    required String body,
    required String bodyWithoutCount,
  });

  /// `EngineApi.wipeAppData` does this too.
  Future<void> turnOff();
}
