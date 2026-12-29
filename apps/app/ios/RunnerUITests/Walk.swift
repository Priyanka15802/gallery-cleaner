import XCTest

/// What a person does and sees, for the tests that walk through the app from the
/// outside. It finds everything by what VoiceOver says, and leaves a picture of
/// every screen.
class Walk: XCTestCase {
  let app = XCUIApplication()
  let homeScreen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
  var words: [String: Any] = [:]
  var pictures = URL(fileURLWithPath: NSTemporaryDirectory())
  var count = 0

  override func setUpWithError() throws {
    continueAfterFailure = false
    let given = ProcessInfo.processInfo.environment
    // The simulator sees the computer's own files.
    let file = try XCTUnwrap(given["WALK_WORDS"], "Start this with a script in apps/app/tool")
    pictures = URL(fileURLWithPath: try XCTUnwrap(given["WALK_PICTURES"]))
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: file)))
    words = try XCTUnwrap(json as? [String: Any])
  }

  override func tearDown() {
    if let run = testRun, run.totalFailureCount > 0 { picture("failed") }
  }

  // MARK: What a person does

  /// The button at the bottom, then the same one in our own question.
  func move() {
    press("reviewMove")
    see(button("cancel"))
    settle()
    picture("move-question")
    press("reviewMove")
  }

  func openShelf(_ key: String) {
    tap(find(button(key)))
    settle()
  }

  func press(_ key: String) { tap(find(button(key))) }

  func tap(_ element: XCUIElement) {
    see(element, enabled: true)
    element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    settle()
  }

  /// From the left edge to the right, until the screen with these words is
  /// back. A finger may slip once, but not twice.
  func swipeBack(to key: String) {
    let there = text(key)
    for turn in 1...2 {
      swipeFromTheEdge()
      if there.waitForExistence(timeout: 5) { return }
      print("WALK swipe \(turn) did not go back to \(key)")
    }
    fail("The swipe from the edge does not go back to \(key)")
  }

  func swipeFromTheEdge() {
    let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
    let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
    from.press(forDuration: 0.05, thenDragTo: to)
    settle()
  }

  /// Taps Continue and answers the phone's question about photos. A slow simulator
  /// that was just erased sometimes never shows it (B71). Then a person tries once
  /// more, and so does this, but it says so. A second time is a failure.
  func askForPhotos(_ names: [String], picture name: String? = nil) {
    let goOn = button("permissionButton")
    tap(find(goOn))
    let trial = ["none-", "some-"].contains(ProcessInfo.processInfo.environment["WALK_PREFIX"] ?? "")
    if trial { settle(20) } else if answered(names, picture: name) { return }
    // While the phone's answer is awaited, the button rests.
    let waiting = goOn.exists && !goOn.isEnabled
    let what = waiting ? "the app still waits for it" : "Continue is free again"
    print("WALK no question about photos, \(what)")
    picture("no-question")
    if waiting {
      app.terminate()
      app.launch()
      press("welcomeButton")
    }
    press("permissionButton")
    answer(names, picture: name)
  }

  /// The question belongs to the system, and which process shows it differs
  /// between versions of iOS.
  func answer(_ names: [String], picture name: String? = nil) {
    if !answered(names, picture: name) {
      fail("No button \(names)", homeScreen.debugDescription)
    }
  }

  /// False when the question does not come within two minutes.
  private func answered(_ names: [String], picture name: String?) -> Bool {
    let end = Date().addingTimeInterval(120)
    while Date() < end {
      for place in [app, homeScreen] {
        for label in names where place.buttons[label].exists {
          settle()
          if let name { picture(name) }
          place.buttons[label].tap()
          settle()
          return true
        }
      }
      Thread.sleep(forTimeInterval: 0.5)
    }
    return false
  }

  // MARK: What is on the screen

  /// The app's own words, up to the first thing that changes in them.
  func beginning(_ key: String) -> String {
    guard let whole = words[key] as? String, let part = whole.split(separator: "{").first,
      !whole.hasPrefix("{")
    else {
      XCTFail("No words for \(key)")
      return key
    }
    return String(part)
  }

  /// The app's own words, with any number or name in the gaps, and whatever
  /// VoiceOver says after them.
  func pattern(_ key: String) -> String {
    guard let whole = words[key] as? String else {
      XCTFail("No words for \(key)")
      return key
    }
    return whole.replacingOccurrences(of: "\\{[^}]*\\}", with: "*", options: .regularExpression)
      + "*"
  }

  /// Flutter may join the lines of one thing into one label.
  func said(_ key: String) -> NSPredicate {
    let words = beginning(key)
    return NSPredicate(format: "label == %@ OR label BEGINSWITH %@", words, words + "\n")
  }

  func text(_ key: String) -> XCUIElement {
    app.descendants(matching: .any).matching(
      NSPredicate(format: "label CONTAINS %@", beginning(key))
    ).firstMatch
  }

  func button(_ key: String) -> XCUIElement {
    // Some buttons say more than they show, such as "See them. Exact copies".
    let more = NSPredicate(format: "label BEGINSWITH %@", beginning(key) + ". ")
    return app.buttons.matching(
      NSCompoundPredicate(orPredicateWithSubpredicates: [said(key), more])
    ).firstMatch
  }

  @discardableResult
  func see(_ element: XCUIElement, within: Double = 60, enabled: Bool = false)
    -> XCUIElement
  {
    let end = Date().addingTimeInterval(within)
    while Date() < end {
      if element.exists && (!enabled || element.isEnabled) { return element }
      Thread.sleep(forTimeInterval: 0.5)
    }
    fail("Not seen: \(element)")
    return element
  }

  /// Scrolls down to it, and back up when it is above.
  @discardableResult
  func find(_ element: XCUIElement) -> XCUIElement {
    let screen = app.windows.firstMatch.frame
    for turn in 0..<24 {
      if element.waitForExistence(timeout: turn == 0 ? 20 : 1) {
        let middle = element.frame.midY
        // Not under the bar at the top, nor under the line at the bottom.
        if middle > 60 && middle < screen.height - 25 && element.isHittable { return element }
      }
      let up = turn % 12 < 8
      app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.7 : 0.4)).press(
        forDuration: 0.05,
        thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.35 : 0.85)))
      settle()
    }
    fail("Not found by scrolling: \(element)")
    return element
  }

  /// Until what slides has arrived.
  func settle(_ seconds: Double = 1) { Thread.sleep(forTimeInterval: seconds) }

  func fail(_ what: String, _ more: String = "") {
    XCTFail("\(what)\nON-THE-SCREEN\n\(app.debugDescription)\n\(more)")
  }

  /// Also writes down what VoiceOver would find there.
  func picture(_ name: String) {
    count += 1
    let prefix = ProcessInfo.processInfo.environment["WALK_PREFIX"] ?? ""
    let file = pictures.appendingPathComponent(String(format: "%@%02d-%@", prefix, count, name))
    print("WALK \(Date()) \(file.lastPathComponent)")
    try? XCUIScreen.main.screenshot().pngRepresentation.write(
      to: file.appendingPathExtension("png"))
    try? app.debugDescription.write(
      to: file.appendingPathExtension("txt"), atomically: true, encoding: .utf8)
  }
}
