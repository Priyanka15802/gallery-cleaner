import XCTest

/// The first week of January, as somebody lives it who installs the app on the 1st (B82).
/// `tool/walk_on_iphone.sh week` sets the clock and brings new images before each of these.
final class WeekTests: Walk {
  /// The first search, the clean of 51, a round of 11, and where the images are then.
  func testDayOne() {
    app.launch()
    see(text("welcomeLine"))
    picture("welcome")
    start()
    picture("permission")
    askForPhotos(["Allow Full Access"])
    see(text("shelvesTitle"))
    picture("search-begins")
    searchOver()
    down("shelves")

    openShelf("shelfFestivals")
    down("festivals")
    move()
    answer(["Delete", "Allow"], picture: "the-phones-question")
    see(text("doneTitle"), within: 120)
    settle(3)
    down("done")
    press("doneMore")
    see(moveButton, enabled: true)
    picture("the-rest")
    tap(moveButton)
    answer(["Delete", "Allow"])
    settle(4)
    picture("after-a-round")
    swipeBack(to: "shelvesTitle")
    settle()
    picture("shelves-after")
    press("binTitle")
    settle(2)
    down("bin")
    swipeBack(to: "shelvesTitle")

    remindMe()
    year()
  }

  /// Only as far as the reminders.
  func testRemindMe() {
    app.launch()
    start()
    askForPhotos(["Allow Full Access"])
    see(text("shelvesTitle"))
    searchOver()
    remindMe()
    XCUIDevice.shared.press(.home)
  }

  /// A later day, with what came in since.
  func testALaterDay() {
    app.launch()
    settle(2)
    picture("welcome-back")
    press("welcomeButton")
    see(text("shelvesTitle"))
    searchOver()
    down("shelves")
    openShelf("shelfFestivals")
    down("festivals")
    swipeBack(to: "shelvesTitle")
    year()
  }

  /// Whether a notice stands on the phone at this moment.
  func testNotices() {
    homeScreen.activate()
    let top = homeScreen.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.0))
    top.press(
      forDuration: 0.1,
      thenDragTo: homeScreen.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8)))
    settle(3)
    picture("notices")
  }

  private func remindMe() {
    press("settingsTitle")
    tap(
      find(
        app.switches.matching(
          NSPredicate(format: "label BEGINSWITH %@", beginning("remindersTitle"))
        ).firstMatch))
    answer(["Allow"])
    settle()
    picture("reminders")
    swipeBack(to: "shelvesTitle")
  }

  private func searchOver() {
    let over = app.descendants(matching: .any).matching(
      NSCompoundPredicate(
        orPredicateWithSubpredicates: ["scanNothingMoves", "scanNothingPicked"].map {
          NSPredicate(format: "label CONTAINS %@", beginning($0))
        })
    ).firstMatch
    see(over, within: 3600)
    settle(2)
  }

  private func year() {
    let name = (words["yearTitle"] as? String ?? "").replacingOccurrences(
      of: "{year}", with: "2026")
    let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    guard row.waitForExistence(timeout: 5) else {
      print("WALK there is no year")
      return
    }
    tap(find(row))
    down("year")
    swipeBack(to: "shelvesTitle")
  }

  /// A picture of each part of the page, and back to its top.
  private func down(_ name: String) {
    settle()
    picture(name)
    for part in 2...4 {
      let before = XCUIScreen.main.screenshot().pngRepresentation
      app.swipeUp()
      settle(2)
      if XCUIScreen.main.screenshot().pngRepresentation == before { break }
      picture("\(name)-\(part)")
    }
    for _ in 0..<4 { app.swipeDown() }
    settle()
  }
}
