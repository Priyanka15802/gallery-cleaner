/// How far the careful look for people has come on `Shelf.notSure`.
final class CarefulLook {
  const CarefulLook({required this.passed, required this.waiting});

  /// The images on which that look has found nobody. It can still miss
  /// somebody, so never say that nobody is on them.
  final Set<String> passed;

  /// How many greetings, wishes and sayings there still wait for it. Those
  /// that could not be looked at are not counted, and never pass.
  final int waiting;
}

/// Looks for people on the greetings, wishes and sayings of `Shelf.notSure` as
/// carefully as before a tick in advance. The search itself looks at them only
/// quickly, because it never ticks them.
///
/// The same object is also the `EngineApi`.
abstract interface class CarefulLookApi {
  /// Goes on with that look for as long as somebody listens, the newest images
  /// first, and tells at once and then from time to time how far it is. Ends
  /// when nothing waits, or when it cannot go on.
  ///
  /// Listen once a search is over, and when the person opens that shelf. Several
  /// may listen to calls of their own, and it is still one look. An image on
  /// which somebody was found is never among [CarefulLook.passed], and
  /// `EngineApi.findings` puts it where images with people go.
  Stream<CarefulLook> lookCarefully();
}
