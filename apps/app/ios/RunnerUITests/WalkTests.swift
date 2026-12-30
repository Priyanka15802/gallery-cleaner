import XCTest

/// Walks through the whole app from the outside, as a person does, on the real
/// engine: `tool/walk_on_iphone.sh` starts it. It deletes photos, so it is only
/// for a simulator.
final class WalkTests: Walk {
  /// From the first start to the bin. The other tests need what this one allows
  /// and finds.
  func testMoving() {
    app.launch()
    see(text("welcomeLine"))
    picture("welcome")
    start()
    picture("before-the-question")
    askForPhotos(["Allow Full Access"], picture: "photos-question")

    see(text("shelvesTitle"))
    picture("search-begins")
    press("noticeOffer")
    answer(["Allow"], picture: "notices-question")
    see(text("noticeOn"))
    picture("tell-me-when-done")
    // Offered while the search still runs, or at its end at the latest.
    see(button("firstSee"), within: 900, enabled: true)
    picture("first-card")
    press("firstSee")
    // Take a look has nothing ticked, so the button may rest.
    see(button("reviewMove"))
    picture("first-shelf")

    // As every iPhone app goes back.
    swipeBack(to: "shelvesTitle")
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

    // The second clean of the same day. Done has one of the person's own photos now, if
    // the phone found it in time.
    openShelf("shelfCopies")
    picture("copies")
    move()
    answer(["Delete", "Allow"])
    see(text("doneTitle"))
    settle(3)
    picture("done-again")
    app.swipeUp()
    settle()
    picture("done-again-further-down")
    press("backToShelves")
    see(text("shelvesTitle"))
  }

  /// On a phone that has only its owner's own photos.
  func testNoForwards() {
    app.launch()
    start()
    askForPhotos(["Allow Full Access"])
    see(text("nothingFound"), within: 600)
    picture("nothing-found")
    app.swipeUp()
    settle()
    picture("nothing-found-further-down")
  }

  /// Somebody who shares only two photos. The phone must not ask for more by itself,
  /// and the app's own button must lead to where all can be allowed.
  func testSomePhotos() {
    app.launch()
    start()
    askForPhotos(["Limit Access…", "Limit Access...", "Limit Access"])
    settle(5)
    picture("choose-photos")
    let photos = app.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo'"))
    see(photos.firstMatch)
    for number in 0..<2 {
      photos.element(boundBy: number).coordinate(
        withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
      settle()
    }
    picture("two-chosen")
    answer(["Done", "Add"])
    see(text("permissionSelectedTitle"))
    picture("only-some")
    press("permissionUseSelected")
    see(text("shelvesTitle"))
    nothingAsked("some-first-search")

    // The phone would ask once after every start.
    app.terminate()
    app.launch()
    press("welcomeButton")
    see(text("shelvesTitle"))
    nothingAsked("some-second-start")

    // On a simulator with iOS 26.5, Settings opens on its first page and not on the
    // app's own, so the walk ends here.
    press("permissionAllowAll")
    let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    XCTAssert(settings.wait(for: .runningForeground, timeout: 30), "Settings did not open")
    settle(5)
    picture("some-phone-settings")
  }

  /// Apple's sheet "Select More Photos" and "Keep Current Selection".
  private func nothingAsked(_ name: String) {
    let sheet = NSPredicate(
      format: "label CONTAINS[c] 'Keep Current' OR label CONTAINS[c] 'Select More'")
    let end = Date().addingTimeInterval(20)
    while Date() < end {
      for place in [app, homeScreen] where place.buttons.matching(sheet).firstMatch.exists {
        picture("\(name)-asked")
        fail("The phone asks for more photos by itself", place.debugDescription)
        return
      }
      settle()
    }
    picture(name)
  }

  func testTrial() {
    app.launch()
    let idle = Double(ProcessInfo.processInfo.environment["WALK_IDLE"] ?? "0") ?? 0
    see(button("welcomeButton"))
    _ = app.staticTexts["never"].waitForExistence(timeout: idle)
    for (key, there) in [("welcomeButton", text("permissionTitle"))] {
      for turn in 1...4 {
        let one = find(button(key))
        print("WALK \(Date()) tap \(turn) on \(key) \(one.frame) hittable \(one.isHittable)")
        one.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        if there.waitForExistence(timeout: 25) {
          print("WALK \(Date()) \(key) worked at tap \(turn)")
          break
        }
        print("WALK LOST \(key)")
        picture("lost")
      }
    }
    _ = app.staticTexts["never"].waitForExistence(timeout: idle)
    for turn in 1...4 {
      let one = button("permissionButton")
      print("WALK \(Date()) tap \(turn) on permission, exists \(one.exists)")
      tap(find(one))
      if answered(["Allow Full Access"], picture: nil, within: 60) {
        print("WALK \(Date()) question answered at tap \(turn)")
        see(text("shelvesTitle"))
        return
      }
      print("WALK LOST permission, enabled \(one.exists && one.isEnabled)")
      picture("lost")
      if one.exists && !one.isEnabled && answered(["Allow Full Access"], picture: nil, within: 60) { return }
    }
    fail("never")
  }

  /// Opened anew after testMoving, with everything found still there.
  func testTheOtherScreens() {
    app.launch()
    press("welcomeButton")
    see(text("scanNothingMoves"), within: 300)
    picture("opened-again")

    openShelf("spaceTitle")
    picture("space")
    swipeBack(to: "shelvesTitle")
    for (key, name) in [
      ("screenshotsTitle", "screenshots"), ("yearTitle", "year"), ("yearTitleSoFar", "year"),
    ] {
      // Not every phone has them, and in spring a new year has too few forwards.
      let row = app.buttons.matching(NSPredicate(format: "label LIKE %@", pattern(key))).firstMatch
      guard row.waitForExistence(timeout: 2) else {
        print("WALK there is no \(key)")
        continue
      }
      tap(find(row))
      settle()
      picture(name)
      app.swipeUp()
      settle()
      picture("\(name)-further-down")
      swipeBack(to: "shelvesTitle")
    }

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

  /// The last one, because nothing is left after it.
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
}
