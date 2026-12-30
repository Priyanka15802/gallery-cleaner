import XCTest

/// Ten minutes of blind taps on the app, for blind_taps_on_iphone.sh. That script puts this
/// file in the place of WalkTests.swift while it builds, because the app's folder belongs to
/// Track B. It deletes photos, so it is only for a simulator.
final class BlindTaps: Walk {
  /// The same start number gives the same taps.
  private struct Dice: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
      state &+= 0x9E37_79B9_7F4A_7C15
      var z = state
      z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
      z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
      return z ^ (z >> 31)
    }
  }

  func testTapping() throws {
    let given = ProcessInfo.processInfo.environment
    var dice = Dice(state: UInt64(given["TAPS_START"] ?? "") ?? 1000)
    let seconds = Double(given["TAPS_SECONDS"] ?? "") ?? 600
    app.launch()
    press("welcomeButton")
    press("permissionButton")
    answer(["Allow Full Access"])
    see(text("shelvesTitle"))

    var taps = 0
    let begun = Date()
    while Date().timeIntervalSince(begun) < seconds {
      let x = Double.random(in: 0.01...0.99, using: &dice)
      let y = Double.random(in: 0.04...0.98, using: &dice)
      // Seen from the home screen, a tap reaches whatever lies on top, also the phone's own
      // question, and nothing tidies up for it.
      let spot = homeScreen.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
      let what = Int.random(in: 0..<100, using: &dice)
      print(String(format: "TAP %.1f %d %.3f %.3f", Date().timeIntervalSince(begun), what, x, y))
      switch what {
      case 0..<82:
        spot.tap()
        taps += 1
      case 82..<84: spot.doubleTap()
      case 84..<86: spot.press(forDuration: 0.8)
      case 86..<92:
        let to = CGVector(dx: x, dy: Double.random(in: 0.1...0.9, using: &dice))
        spot.press(forDuration: 0.05, thenDragTo: homeScreen.coordinate(withNormalizedOffset: to))
      case 92..<96: swipeFromTheEdge()
      case 96..<98:
        let ways: [UIDeviceOrientation] = [.portrait, .landscapeLeft, .landscapeRight]
        XCUIDevice.shared.orientation = ways.randomElement(using: &dice)!
      default: XCUIDevice.shared.press(.home)
      }
      switch app.state {
      case .runningForeground: break
      case .notRunning:
        picture("closed")
        return XCTFail("The app closed after \(taps) taps")
      default: app.activate()
      }
    }
    print("WALK \(taps) taps in \(Int(seconds)) seconds")
    XCUIDevice.shared.orientation = .portrait
    settle()
    picture("after-the-taps")
    // It still answers.
    app.activate()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
    XCTAssertTrue(app.descendants(matching: .any).count > 3, "There is nothing on the screen")
  }

  /// Opened anew with the same data: the search comes to its end, and an image can be moved.
  func testWalkingAfterwards() {
    app.launch()
    // A tap may have chosen another language.
    let english = app.buttons["English"].firstMatch
    if english.waitForExistence(timeout: 10) { tap(english) }
    press("welcomeButton")
    if text("scanStopped").waitForExistence(timeout: 5) { press("scanContinue") }
    see(text("scanNothingMoves"), within: 1500)
    picture("search-done")
    openShelf("shelfGoodMorning")
    let images = app.descendants(matching: .any).matching(
      NSPredicate(format: "label BEGINSWITH %@", beginning("imageFrom")))
    see(images.firstMatch)
    // The button says "Move to bin", or "Move 51 of 77" while more are ticked (B77).
    let mover = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Move '")).firstMatch
    if !see(mover).isEnabled { tap(images.firstMatch) }
    move()
    answer(["Delete", "Allow"])
    see(text("doneTitle"))
    settle(3)
    picture("done")
    if button("backToShelves").exists {
      press("backToShelves")
    } else {
      // Done leads on to the rest, and the shelf lies below it.
      swipeFromTheEdge()
      swipeFromTheEdge()
    }
    see(text("shelvesTitle"))
    settle(3)
  }
}
