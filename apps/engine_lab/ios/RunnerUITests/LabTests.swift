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
