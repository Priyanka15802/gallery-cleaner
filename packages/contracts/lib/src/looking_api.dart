/// Which images a search is opening right now, so that the person sees it work
/// from the first seconds on, also before the first shelf is there.
///
/// The same object is also the `EngineApi`. Track A implements it, Track B
/// calls it.
abstract interface class LookingApi {
  /// The id of each image at the moment when a search opens it, for
  /// `EngineApi.thumbnail`. Never a photo that is known to be from the camera.
  ///
  /// It says nothing about the image: say no word about one, and offer nothing
  /// for it. It can be a paper or show people. There can be many in a second,
  /// so show only some of them. Whoever listens late has missed the earlier
  /// ones, and several may listen.
  Stream<String> get lookingAt;
}
