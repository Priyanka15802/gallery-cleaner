import XCTest

/// Walks through the whole app from the outside, as a person does, on the real
/// engine: `tool/walk_on_iphone.sh` starts it. It deletes photos, so it is only
/// for a simulator. It finds everything by what VoiceOver says, and leaves a
/// picture of every screen.
final class WalkTests: XCTestCase {
  private let app = XCUIApplication()
  private let homeScreen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
  private var words: [String: Any] = [:]
  private var pictures = URL(fileURLWithPath: NSTemporaryDirectory())
  private var count = 0

  override func setUpWithError() throws {
    continueAfterFailure = false
    let given = ProcessInfo.processInfo.environment
    // The simulator sees the computer's own files.
    let file = try XCTUnwrap(given["WALK_WORDS"], "Start this with tool/walk_on_iphone.sh")
    pictures = URL(fileURLWithPath: try XCTUnwrap(given["WALK_PICTURES"]))
    let json = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: file)))
    words = try XCTUnwrap(json as? [String: Any])
  }

  override func tearDown() {
    if let run = testRun, run.totalFailureCount > 0 { picture("failed") }
  }

  func testMoving() {
    app.launch()
    see(text("welcomeLine"))
    picture("welcome")
    press("welcomeButton")
    see(text("permissionTitle"))
    picture("before-the-question")
    press("permissionButton")
    answer(["Allow Full Access"], picture: "photos-question")

    see(text("shelvesTitle"))
    picture("search-begins")
    // Offered while the search still runs, or at its end at the latest.
    see(button("firstSee"), within: 900, enabled: true)
    picture("first-card")
    press("firstSee")
    // Take a look has nothing ticked, so the button may rest.
    see(button("reviewMove"))
    picture("first-shelf")

    // As every iPhone app goes back.
    swipeBack(to: "shelvesTitle")
    see(text("shelvesTitle"))
    see(text("scanNothingMoves"), within: 1500)
    picture("search-done")
    app.swipeUp()
    settle()
    picture("shelves-further-down")
    app.swipeDown()
    app.swipeDown()

    openShelf("shelfGoodMorning")
    let images = app.descendants(matching: .any).matching(
      NSPredicate(format: "label BEGINSWITH %@", beginning("imageFrom")))
    see(images.firstMatch)
    picture("good-morning")
    images.firstMatch.press(forDuration: 1)
    see(text("whyHere"))
    picture("one-image")
    tap(app.buttons["Close"].firstMatch)

    move()
    answer(["Don’t Allow", "Don't Allow", "Cancel"], picture: "delete-question")
    see(text("moveCancelled"))
    picture("said-no")
    settle(6)
    move()
    answer(["Delete", "Allow"])
    see(text("doneTitle"))
    settle(3)
    picture("done")
    app.swipeUp()
    settle()
    picture("done-further-down")
    press("backToShelves")
    see(text("shelvesTitle"))
    picture("shelves-after")

    press("binTitle")
    see(text("binStepsEmptyTitle"))
    picture("bin")
    app.swipeUp()
    settle()
    picture("bin-further-down")
    swipeBack(to: "shelvesTitle")
    see(text("shelvesTitle"))

  }

  /// Opened anew after testMoving, with everything found still there.
  func testTheOtherScreens() {
    app.launch()
    press("welcomeButton")
    see(text("scanNothingMoves"), within: 300)
    picture("opened-again")

    openShelf("shelfNotSure")
    settle()
    picture("take-a-look")
    press("swipeStart")
    see(button("swipeKeep"), enabled: true)
    settle()
    picture("one-by-one")
    tap(app.buttons["Close"].firstMatch)
    swipeBack(to: "shelvesTitle")
    openShelf("shelfBirthdays")
    settle()
    picture("birthdays")
    press("reviewMove")
    see(text("proOnce"))
    settle(3)
    picture("pro")
    swipeBack(to: "reviewMove")
    swipeBack(to: "shelvesTitle")
    openShelf("shelfProtected")
    settle()
    picture("kept-safe")
    swipeBack(to: "shelvesTitle")
    openShelf("videosTitle")
    settle(3)
    picture("videos")
    swipeBack(to: "shelvesTitle")

    press("settingsTitle")
    see(text("settingsLanguage"))
    picture("settings")
    for (row, name) in [
      ("sourceTitle", "at-the-source"), ("howTitle", "how-it-works"), ("privacyTitle", "privacy"),
    ] {
      press(row)
      settle()
      picture(name)
      swipeBack(to: "settingsTextSize")
    }
    find(text("eraseTitle"))
    picture("settings-further-down")

  }

  func testErasing() {
    app.launch()
    press("welcomeButton")
    see(text("scanNothingMoves"), within: 300)
    press("settingsTitle")
    press("eraseTitle")
    see(text("eraseAsk"))
    settle()
    picture("erase")
    press("eraseNow")
    see(text("eraseDone"))
    picture("erased")

    // The search begins anew, so nothing found before is left.
    press("welcomeButton")
    see(text("scanLooking"))
    see(button("scanStop"))
    picture("after-erasing")
    press("scanStop")
    see(text("scanStopped"))
    picture("stopped")
  }

  /// TRIAL: does the Photos app look as our steps say?
  func testPhotosApp() {
    let photos = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
    photos.launch()
    settle(8)
    picture("photos")
    func dump() {
      print("WALK Attributes")
      let lines = photos.debugDescription.split(separator: "\n").filter { $0.contains("label:") }
      for line in lines { print("DUMP \(line.trimmingCharacters(in: .whitespaces))") }
    }
    func go(_ name: String, scroll: Bool = false) {
      for _ in 0..<(scroll ? 12 : 2) {
        for it in photos.descendants(matching: .any).matching(
          NSPredicate(format: "label == %@ OR label BEGINSWITH %@", name, name + ",")
        ).allElementsBoundByIndex.reversed() {
          let frame = it.frame
          if frame.width > 0 && frame.midX > 0 && frame.midX < 400 && frame.midY > 60 && frame.midY < (scroll ? 760 : 870) {
            it.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            settle(5)
            picture("photos-" + name.replacingOccurrences(of: " ", with: "-"))
            dump()
            return
          }
        }
        if scroll { photos.swipeUp() }
        settle()
      }
      print("WALK nothing called \(name)")
      picture("photos-without-" + name.replacingOccurrences(of: " ", with: "-"))
      dump()
    }
    go("Continue")
    go("Collections")
    go("Recently Deleted", scroll: true)
    if photos.buttons["View Album"].exists { go("View Album") }
    go("Select")
    photos.coordinate(withNormalizedOffset: CGVector(dx: 0.17, dy: 0.3)).tap()
    settle(2)
    picture("photos-one-selected")
    dump()
    if photos.buttons["Recover"].exists { go("Recover") } else { go("More") }
  }

  /// The same first screens in Hindi, in the dark and with large text, as the
  /// phone is set by the script. Photos are allowed by now.
  func testALook() {
    app.launch()
    settle(3)
    picture("welcome")
    press("welcomeButton")
    settle(4)
    picture("shelves")
    app.swipeUp()
    settle()
    picture("shelves-further-down")
    app.swipeDown()
    app.swipeDown()
    press("binTitle")
    settle()
    picture("bin")
    swipeBack(to: "shelvesTitle")
    press("settingsTitle")
    settle()
    picture("settings")
  }

  // MARK: What a person does

  /// The button at the bottom, then the same one in our own question.
  private func move() {
    press("reviewMove")
    see(button("cancel"))
    settle()
    picture("move-question")
    press("reviewMove")
  }

  private func openShelf(_ key: String) {
    tap(find(button(key)))
    settle()
  }

  private func press(_ key: String) { tap(find(button(key))) }

  private func tap(_ element: XCUIElement) {
    see(element, enabled: true)
    element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    settle()
  }

  /// From the left edge to the right, until the screen with these words is
  /// back. A finger may slip once, but not twice.
  private func swipeBack(to key: String) {
    let there = text(key)
    for turn in 1...2 {
      swipeFromTheEdge()
      if there.waitForExistence(timeout: 5) { return }
      print("WALK swipe \(turn) did not go back to \(key)")
    }
    fail("The swipe from the edge does not go back to \(key)")
  }

  private func swipeFromTheEdge() {
    let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
    let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
    from.press(forDuration: 0.05, thenDragTo: to)
    settle()
  }

  /// The question belongs to the system, and which process shows it differs
  /// between versions of iOS.
  private func answer(_ names: [String], picture name: String? = nil) {
    let end = Date().addingTimeInterval(120)
    while Date() < end {
      for place in [app, homeScreen] {
        for label in names where place.buttons[label].exists {
          settle()
          if let name { picture(name) }
          place.buttons[label].tap()
          settle()
          return
        }
      }
      Thread.sleep(forTimeInterval: 0.5)
    }
    fail("No button \(names)", homeScreen.debugDescription)
  }

  // MARK: What is on the screen

  /// The app's own words, up to the first thing that changes in them.
  private func beginning(_ key: String) -> String {
    guard let whole = words[key] as? String, let part = whole.split(separator: "{").first,
      !whole.hasPrefix("{")
    else {
      XCTFail("No words for \(key)")
      return key
    }
    return String(part)
  }

  /// Flutter may join the lines of one thing into one label.
  private func said(_ key: String) -> NSPredicate {
    let words = beginning(key)
    return NSPredicate(format: "label == %@ OR label BEGINSWITH %@", words, words + "\n")
  }

  private func text(_ key: String) -> XCUIElement {
    app.descendants(matching: .any).matching(
      NSPredicate(format: "label CONTAINS %@", beginning(key))
    ).firstMatch
  }

  private func button(_ key: String) -> XCUIElement {
    // Some buttons say more than they show, such as "See them. Exact copies".
    let more = NSPredicate(format: "label BEGINSWITH %@", beginning(key) + ". ")
    return app.buttons.matching(
      NSCompoundPredicate(orPredicateWithSubpredicates: [said(key), more])
    ).firstMatch
  }

  @discardableResult
  private func see(_ element: XCUIElement, within: Double = 60, enabled: Bool = false)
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
  private func find(_ element: XCUIElement) -> XCUIElement {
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
  private func settle(_ seconds: Double = 1) { Thread.sleep(forTimeInterval: seconds) }

  private func fail(_ what: String, _ more: String = "") {
    XCTFail("\(what)\nON-THE-SCREEN\n\(app.debugDescription)\n\(more)")
  }

  /// Also writes down what VoiceOver would find there.
  private func picture(_ name: String) {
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
