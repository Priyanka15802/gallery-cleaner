import XCTest

/// Answers the phone's own questions, which only a person or a test like this
/// one can do. `lib/iphone_run.dart` makes the phone ask them.
final class LabTests: XCTestCase {
  func testAllowingAllPhotos() {
    let app = launch("allow")
    tap(["Allow Full Access"], in: app)
    wait(for: "finished", in: app)
  }

  func testSayingNoAndThenYes() {
    let app = launch("bin")
    tap(["Don’t Allow", "Don't Allow", "Cancel"], in: app)
    wait(for: "The person said no", in: app)
    tap(["Delete", "Allow"], in: app)
    wait(for: "finished", in: app)
  }

  // Only on this branch, to measure.
  func testOldNotice() {
    let app = launch("oldnotice")
    allowIfAsked(in: app)
    wait(for: "Leave the app now", in: app)
    XCUIDevice.shared.press(.home)
    Thread.sleep(forTimeInterval: 10)
    app.activate()
    let end = Date().addingTimeInterval(20)
    while Date() < end, label("finished", in: app).isEmpty { Thread.sleep(forTimeInterval: 1) }
    for text in app.staticTexts.allElementsBoundByIndex { print("The lab says: old \(text.label)") }
  }

  private func allowIfAsked(in app: XCUIApplication) {
    let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
    if button.waitForExistence(timeout: 15) { button.tap() }
  }

  func testLeavingAndBeingTold() {
    let app = launch("notice")
    allowIfAsked(in: app)
    for words in ["Leave the app now", "Leave the app again"] {
      wait(for: words, in: app)
      print("The lab says: \(label(words, in: app))")
      XCUIDevice.shared.press(.home)
      Thread.sleep(forTimeInterval: 10)
      app.activate()
    }
    let end = Date().addingTimeInterval(20)
    while Date() < end, label("finished", in: app).isEmpty { Thread.sleep(forTimeInterval: 1) }
    for text in app.staticTexts.allElementsBoundByIndex { print("The lab says: new \(text.label)") }
  }

  /// The scan goes on through both, in the same app.
  func testTurningAndLeaving() {
    let app = launch("hard")
    let start = done(in: app, above: 0)
    let opened = label("Open since", in: app)
    for side: UIDeviceOrientation in [.landscapeLeft, .portrait, .landscapeRight, .portrait] {
      XCUIDevice.shared.orientation = side
      Thread.sleep(forTimeInterval: 2)
    }
    let turned = done(in: app, above: start)
    XCUIDevice.shared.press(.home)
    Thread.sleep(forTimeInterval: 30)
    app.activate()
    let after = done(in: app, above: turned)
    XCTAssertEqual(label("Open since", in: app), opened, "The app was opened anew")
    print("Read \(start), after turning \(turned), after leaving \(after)")
  }

  /// Waits until the scan has read more than this many images.
  private func done(in app: XCUIApplication, above: Int) -> Int {
    let end = Date().addingTimeInterval(400)
    while Date() < end {
      let words = label("reading ", in: app).split(separator: " ")
      if words.count > 1, let number = Int(words[1]), number > above { return number }
      Thread.sleep(forTimeInterval: 1)
    }
    XCTFail("No more than \(above) were read in:\n\(app.debugDescription)")
    return above
  }

  private func label(_ beginning: String, in app: XCUIApplication) -> String {
    let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", beginning))
      .firstMatch
    guard found.exists else { return "" }
    // Flutter may join the lines of the screen into one label.
    return found.label.split(separator: "\n").first { $0.hasPrefix(beginning) }.map(String.init)
      ?? ""
  }

  private func launch(_ part: String) -> XCUIApplication {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["LAB_RUN"] = part
    app.launch()
    return app
  }

  /// The question belongs to the system, and which process shows it differs
  /// between versions of iOS.
  private func tap(_ names: [String], in app: XCUIApplication) {
    let homeScreen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let end = Date().addingTimeInterval(120)
    while Date() < end {
      for place in [app, homeScreen] {
        for name in names where place.buttons[name].exists {
          place.buttons[name].tap()
          return
        }
      }
      Thread.sleep(forTimeInterval: 0.5)
    }
    XCTFail("No button \(names) in:\n\(app.debugDescription)\n\(homeScreen.debugDescription)")
  }

  private func wait(for text: String, in app: XCUIApplication) {
    let found = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text))
    XCTAssert(
      found.firstMatch.waitForExistence(timeout: 60), "No \(text) in:\n\(app.debugDescription)")
  }
}
