import Foundation

/// One answer of the phone that may never come, or come twice. Only the first counts.
/// Apple calls it a likely fault that the photo library sometimes never calls back
/// (developer.apple.com/forums/thread/813354).
final class Answer<T>: @unchecked Sendable {
  private let lock = NSLock()
  private var waiting: CheckedContinuation<T, Never>?
  private var quietSeconds = 0

  fileprivate init(_ waiting: CheckedContinuation<T, Never>) {
    self.waiting = waiting
  }

  /// False when it has been answered already.
  @discardableResult
  func give(_ value: T) -> Bool {
    lock.lock()
    let first = waiting
    waiting = nil
    lock.unlock()
    first?.resume(returning: value)
    return first != nil
  }

  /// The phone is at work, so the wait begins anew. [work] is left out once the answer
  /// is given, and never runs at the same time as that.
  func goesOn(_ work: () -> Void) {
    lock.lock()
    defer { lock.unlock() }
    if waiting == nil { return }
    work()
    quietSeconds = 0
  }

  /// Nil once it is answered.
  fileprivate func oneMoreQuietSecond() -> Int? {
    lock.lock()
    defer { lock.unlock() }
    if waiting == nil { return nil }
    quietSeconds += 1
    return quietSeconds
  }
}

/// Far longer than a photo on the phone takes. Dart waits longer than this.
let longestQuiet = 20

/// Asks the phone, and answers with [none] when nothing is heard for [seconds]. [ask] says
/// how to call the question off.
func answer<T>(
  orElse none: T, after seconds: Int = longestQuiet, _ ask: (Answer<T>) -> () -> Void
) async -> T {
  await withCheckedContinuation { waiting in
    let answer = Answer(waiting)
    let callOff = ask(answer)
    Task {
      // Second by second, because a phone that freezes the app behind another one also
      // holds up the answer. A single long wait would then be over at the return.
      var quiet = 0
      while quiet < seconds {
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        guard let now = answer.oneMoreQuietSecond() else { return }
        quiet = now
      }
      if answer.give(none) { callOff() }
    }
  }
}
