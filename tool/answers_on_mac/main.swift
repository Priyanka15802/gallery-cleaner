import Foundation

// See `tool/answers_on_mac.sh`.

func check(_ isRight: Bool, _ what: String) {
  if !isRight {
    print("::error::Wrong: \(what)")
    exit(1)
  }
  print("right: \(what)")
}

func later(_ seconds: Double, _ work: @escaping () -> Void) {
  DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: work)
}

/// Counts from several threads.
final class Count: @unchecked Sendable {
  private let lock = NSLock()
  private var count = 0
  func add() { lock.withLock { count += 1 } }
  var value: Int { lock.withLock { count } }
}

let calledOff = Count()

// The phone answers.
let quick = await answer(orElse: "none", after: 3) { answer in
  later(0.1) { answer.give("image") }
  return calledOff.add
}
check(quick == "image", "an answer arrives")

// The phone answers before the question has been put.
let atOnce = await answer(orElse: "none", after: 3) { answer in
  answer.give("image")
  return calledOff.add
}
check(atOnce == "image", "so does one that comes at once")

// The phone answers twice, which would end an app that passed both on.
let twice = await answer(orElse: "none", after: 3) { answer in
  later(0.1) {
    answer.give("first")
    answer.give("second")
  }
  return calledOff.add
}
check(twice == "first", "only the first answer counts")
try await Task.sleep(nanoseconds: 4_000_000_000)
check(calledOff.value == 0, "nothing that was answered is called off")

// The phone never answers.
var start = Date()
let never = await answer(orElse: "none", after: 2) { _ in calledOff.add }
let waited = Date().timeIntervalSince(start)
check(never == "none" && waited > 1.5 && waited < 6, "without an answer the wait ends")
try await Task.sleep(nanoseconds: 500_000_000)
check(calledOff.value == 1, "and the question is called off")

// A long file comes in pieces, and takes longer than the wait.
let pieces = Count()
start = Date()
let long = await answer(orElse: "none", after: 3) { answer in
  for piece in 1...8 { later(Double(piece)) { answer.goesOn(pieces.add) } }
  later(8.5) { answer.give("whole") }
  return calledOff.add
}
check(long == "whole" && pieces.value == 8, "a long file is read to its end")

// It stops in the middle, and goes on when nobody waits any more.
let half = Count()
let broken = await answer(orElse: "none", after: 2) { answer in
  later(0.1) { answer.goesOn(half.add) }
  later(6) { answer.goesOn(half.add) }
  later(6.1) { answer.give("whole") }
  return calledOff.add
}
check(broken == "none", "one that stops in the middle is given up")
try await Task.sleep(nanoseconds: 6_000_000_000)
check(half.value == 1, "and its late pieces are left out")
