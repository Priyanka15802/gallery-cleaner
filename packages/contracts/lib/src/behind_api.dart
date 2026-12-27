/// A search that goes on while the person uses other apps, without a charger.
///
/// It goes on only when the person has started it. The phone then shows a quiet
/// notification with its progress and a button to stop it. The same object is
/// also the `EngineApi`. Track A implements it, Track B calls it, for everyone.
abstract interface class BehindApi {
  /// Whether this phone and this build can do that. Only then may the app say
  /// that other apps can be used meanwhile.
  Future<bool> goesOnBehind();

  /// The words of that notification. Call it before `EngineApi.scan`, and again
  /// when the language changes. Without words nothing goes on behind.
  Future<void> nameSearchBehind({
    /// What Android calls this kind of notification in its settings.
    required String channelName,
    required String title,

    /// The button that ends the search, as Stop does in the app.
    required String stop,
  });
}
