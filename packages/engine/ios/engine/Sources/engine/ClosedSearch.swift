import Flutter

/// Runs `finishSearch` in `closed_search.dart` without a screen.
@MainActor
final class ClosedSearch: ClosedSearchApi {
  private static let library = "package:engine/src/scan/closed_search.dart"
  /// The app waits for this when it opens.
  private static let longestWait: UInt64 = 5_000_000_000

  private let engine = FlutterEngine(
    name: "finish-search", project: nil, allowHeadlessExecution: true)
  private let onEnded: (SearchState) -> Void
  private var isOver = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  init(
    _ registerPlugins: (FlutterPluginRegistry) -> Void,
    onEnded: @escaping (SearchState) -> Void
  ) {
    self.onEnded = onEnded
    engine.run(withEntrypoint: "finishSearch", libraryURI: Self.library)
    ClosedSearchApiSetup.setUp(binaryMessenger: engine.binaryMessenger, api: self)
    registerPlugins(engine)
  }

  /// Later, because the answer to this call still has to go back.
  nonisolated func ended(state: SearchState) throws {
    Task { @MainActor in finish(state) }
  }

  /// Lets it save the images that are open. It ends soon after.
  func stop() {
    if isOver { return }
    // As `ClosedSearchStopApi.stop()` does, but without waiting for an answer: from an
    // engine that is gone it would never come.
    FlutterBasicMessageChannel(
      name: "dev.flutter.pigeon.engine.ClosedSearchStopApi.stop",
      binaryMessenger: engine.binaryMessenger, codec: LaterSearchMessagesPigeonCodec.shared
    ).sendMessage(nil)
    Task {
      try? await Task.sleep(nanoseconds: Self.longestWait)
      finish(.unfinished)
    }
  }

  /// Returns once it writes nothing any more.
  func untilOver() async {
    if isOver { return }
    await withCheckedContinuation { waiting.append($0) }
  }

  private func finish(_ state: SearchState) {
    if isOver { return }
    isOver = true
    ClosedSearchApiSetup.setUp(binaryMessenger: engine.binaryMessenger, api: nil)
    engine.destroyContext()
    onEnded(state)
    waiting.forEach { $0.resume() }
    waiting.removeAll()
  }
}
