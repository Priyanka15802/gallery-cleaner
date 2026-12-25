import UIKit

/// Knows when the person leaves the app and comes back.
@MainActor
final class Presence: NSObject {
  static let shared = Presence()

  private(set) var timesLeft = 0
  private(set) var isAway = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  private override init() {
    super.init()
    if UIApplication.shared.applicationState == .background { left() }
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(left), name: UIApplication.didEnterBackgroundNotification,
      object: nil)
    center.addObserver(
      self, selector: #selector(cameBack), name: UIApplication.didBecomeActiveNotification,
      object: nil)
  }

  /// Returns at once while the app is on the screen.
  func untilBack() async {
    if !isAway { return }
    await withCheckedContinuation { waiting.append($0) }
  }

  @objc private func left() {
    timesLeft += 1
    isAway = true
  }

  @objc private func cameBack() {
    isAway = false
    waiting.forEach { $0.resume() }
    waiting.removeAll()
  }
}
