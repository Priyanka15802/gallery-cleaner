import BackgroundTasks
import Flutter

/// Plans the rest of the app's search for when the phone charges. The phone picks the
/// time, mostly at night.
///
/// The app's `Info.plist` needs `processing` in `UIBackgroundModes`, and
/// `$(PRODUCT_BUNDLE_IDENTIFIER).finish-search` in `BGTaskSchedulerPermittedIdentifiers`.
/// Without them, or without `allow`, a search waits until the app is opened again.
@MainActor
final class LaterSearch: LaterSearchApi {
  private static let id = "\(Bundle.main.bundleIdentifier ?? "").finish-search"
  private static var registerPlugins: ((FlutterPluginRegistry) -> Void)?

  /// Those that may write to the database. They are gone when their app's screen is.
  private static let apps = NSHashTable<LaterSearch>.weakObjects()
  private static weak var searching: LaterSearch?
  private static var task: BGTask?
  private static var closed: ClosedSearch?

  nonisolated init() {}

  static func allow(_ registerPlugins: @escaping (FlutterPluginRegistry) -> Void) {
    let allowed =
      Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]
    guard allowed?.contains(id) == true, self.registerPlugins == nil,
      BGTaskScheduler.shared.register(
        forTaskWithIdentifier: id, using: .main,
        launchHandler: { task in MainActor.assumeIsolated { start(task) } })
    else { return }
    self.registerPlugins = registerPlugins
  }

  func takeTurn() async throws {
    // First, so that no search starts while we wait for the other one to end.
    Self.apps.add(self)
    if let closed = Self.closed {
      closed.stop()
      await closed.untilOver()
    }
  }

  nonisolated func searchIs(state: SearchState) throws {
    MainActor.assumeIsolated { note(state) }
  }

  private func note(_ state: SearchState) {
    switch state {
    case .running:
      Self.searching = self
      Self.plan()
    case .unfinished:
      Self.searching = nil
      Self.end(isOver: false)
    case .over:
      Self.searching = nil
      BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.id)
      Self.end(isOver: true)
      Self.closed?.stop()
    }
  }

  /// Takes the place of an earlier plan.
  private static func plan() {
    guard registerPlugins != nil else { return }
    let request = BGProcessingTaskRequest(identifier: id)
    request.requiresExternalPower = true
    do {
      try BGTaskScheduler.shared.submit(request)
    } catch {
      // The person has turned this off for the app, or this is a simulator.
      NSLog("The phone will not finish this search by itself: \(error)")
    }
  }

  private static func start(_ task: BGTask) {
    // The phone has dropped the plan. It must last until the search is over.
    plan()
    self.task = task
    task.expirationHandler = {
      Task { @MainActor in
        if let closed = Self.closed { closed.stop() } else { Self.end(isOver: false) }
      }
    }
    if apps.allObjects.isEmpty {
      startClosedSearch()
    } else if searching == nil {
      // The search has failed, and the app may still write something else.
      end(isOver: false)
    }
    // Otherwise the app goes on by itself for as long as this task lasts.
  }

  /// Without the app's screen.
  private static func startClosedSearch() {
    guard let registerPlugins, closed == nil else { return end(isOver: false) }
    closed = ClosedSearch(registerPlugins) { state in
      Self.closed = nil
      if state == .over { BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.id) }
      Self.end(isOver: state == .over)
    }
  }

  private static func end(isOver: Bool) {
    task?.setTaskCompleted(success: isOver)
    task = nil
  }

  #if targetEnvironment(simulator)
    /// The simulator never starts a background task, so the lab does it here.
    static func startNow() -> Bool {
      guard apps.allObjects.isEmpty, registerPlugins != nil, closed == nil else { return false }
      startClosedSearch()
      return true
    }
  #endif
}
