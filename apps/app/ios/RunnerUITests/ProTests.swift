import StoreKit
import StoreKitTest
import XCTest

/// Buys Pro in the app, as a person does, in Apple's local test shop
/// (Runner/Pro.storekit), with the pretend gallery: `tool/buy_on_iphone.sh`
/// starts it. No Apple account and no money.
final class ProTests: Walk {
  private var session: SKTestSession!

  override func setUpWithError() throws {
    try super.setUpWithError()
    let file = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .appendingPathComponent("../Runner/Pro.storekit")
      .standardizedFileURL
    session = try SKTestSession(contentsOf: file)
    session.resetToDefaultState()
    session.clearTransactions()
  }

  /// From a Pro shelf, with Apple's own payment sheet: first no, then yes. Then
  /// the shelf can be cleared, Pro outlives a restart, and a refund ends it.
  func testBuying() throws {
    openTheShelves()
    openShelf("shelfBirthdays")
    press("reviewMove")
    seeThePrice()
    picture("pro")

    tap(find(buy))
    pay(["Cancel", "Close", "close"], picture: "payment-sheet")
    seeThePrice()
    XCTAssertFalse(text("proFailed").exists, "Changing one's mind is not a mistake")
    picture("said-no")

    tap(find(buy))
    pay(["Purchase", "Buy", "Confirm"])
    // "You're all set." The app hears of the purchase after this.
    pay(["OK"], picture: "all-set")
    see(text("proOwned"))
    settle(3)
    picture("bought")
    XCTAssertEqual(session.allTransactions().count, 1)

    swipeBack(to: "reviewMove")
    press("reviewMove")
    see(button("cancel"))
    picture("a-pro-shelf-can-be-cleared")

    app.terminate()
    openPro()
    see(text("proOwned"))
    picture("still-there-after-a-restart")

    // The app is open while Apple gives the money back.
    try session.refundTransaction(identifier: bought())
    seeThePrice()
    picture("refunded")
    app.terminate()
    openPro()
    seeThePrice()
  }

  /// A child asks, and a parent answers later: first no, then yes.
  func testWaitingForApproval() throws {
    session.disableDialogs = true
    session.askToBuyEnabled = true
    openPro()
    tap(find(buy))
    see(text("proPending"))
    picture("waiting")
    try session.declineAskToBuyTransaction(identifier: bought())
    settle(3)
    XCTAssertFalse(text("proOwned").exists)
    picture("declined")

    tap(find(buy))
    see(text("proPending"))
    try session.approveAskToBuyTransaction(identifier: bought())
    see(text("proOwned"))
    picture("approved")
  }

  /// The parent says yes while the app is closed.
  func testApprovedWhileClosed() throws {
    session.disableDialogs = true
    session.askToBuyEnabled = true
    openPro()
    tap(find(buy))
    see(text("proPending"))
    app.terminate()
    func shop(_ when: String) {
      let all = session.allTransactions().map {
        "\($0.identifier) state=\($0.state.rawValue) asks=\($0.pendingAskToBuyConfirmation)"
      }
      print("WALK SHOP \(Date()) \(when): \(all)")
    }
    shop("before the yes")
    try session.approveAskToBuyTransaction(identifier: bought())
    shop("after the yes")
    FileManager.default.createFile(atPath: "/tmp/hang", contents: nil)
    let limit = Date().addingTimeInterval(60)
    while !FileManager.default.fileExists(atPath: "/tmp/hung"), Date() < limit {
      Thread.sleep(forTimeInterval: 0.5)
    }
    print("WALK SHOP \(Date()) hangs=\(FileManager.default.fileExists(atPath: "/tmp/hung"))")
    openPro()
    print("WALK SHOP \(Date()) page open, owned=\(text("proOwned").exists) price=\(buy.exists)")
    let start = Date()
    if text("proOwned").waitForExistence(timeout: 200) {
      print("WALK RESULT owned after \(Int(Date().timeIntervalSince(start))) s at \(Date())")
      return
    }
    app.terminate()
    openPro()
    let later = text("proOwned").waitForExistence(timeout: 30)
    print("WALK RESULT missed, after another start owned=\(later)")
    XCTFail("missed")
  }

  /// Nothing to restore, then a purchase made on another phone.
  func testRestoring() throws {
    session.disableDialogs = true
    openPro()
    seeThePrice()
    press("proRestore")
    see(text("proNotFound"))
    picture("nothing-to-restore")
    app.terminate()

    try session.buyProduct(productIdentifier: "pro_lifetime")
    openPro()
    see(text("proOwned"))
    picture("bought-on-another-phone")
  }

  /// No connection to the shop, and a payment that fails.
  @available(iOS 17.0, *)
  func testTheShopIsAway() throws {
    session.disableDialogs = true
    now {
      try await $0.setSimulatedError(
        .generic(.networkError(URLError(.notConnectedToInternet))), forAPI: .loadProducts)
    }
    openPro()
    see(text("proUnavailable"))
    picture("shop-away")
    now { try await $0.setSimulatedError(nil, forAPI: .loadProducts) }
    press("proTryAgain")
    seeThePrice()

    now { try await $0.setSimulatedError(.purchase(.productUnavailable), forAPI: .purchase) }
    tap(find(buy))
    see(text("proFailed"))
    picture("payment-failed")
    // Setting this mistake to nil is not enough in iOS 26.2: the next purchase fails too.
    session.resetToDefaultState()
    session.disableDialogs = true
    tap(find(buy))
    see(text("proOwned"))
  }

  // MARK: The way there

  /// The pretend gallery forgets between two starts that it was allowed.
  private func openTheShelves() {
    app.launch()
    press("welcomeButton")
    press("permissionButton")
    see(text("scanNothingMoves"), within: 300)
  }

  private func openPro() {
    app.launch()
    press("welcomeButton")
    press("permissionButton")
    press("settingsTitle")
    press("proTitle")
    settle()
  }

  // MARK: The shop

  /// The button ends with the price, which comes from the shop.
  private var buy: XCUIElement {
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", beginning("proBuy"))).firstMatch
  }

  private func seeThePrice() {
    see(buy, enabled: true)
    XCTAssertTrue(buy.label.contains("₹199"), buy.label)
  }

  /// The newest purchase, which may still wait.
  private func bought() throws -> UInt {
    let all = session.allTransactions()
    print("WALK shop: \(all.map { "\($0.identifier) \($0.state.rawValue)" })")
    return try XCTUnwrap(all.max { $0.identifier < $1.identifier }).identifier
  }

  /// Apple's sheet belongs to another process. Only the two that show it are asked,
  /// because each question can time out on a slow Mac, and that ends the test.
  private func pay(_ names: [String], picture name: String? = nil) {
    let places = [homeScreen, XCUIApplication(bundleIdentifier: "com.apple.PassbookUIService")]
    let end = Date().addingTimeInterval(60)
    while Date() < end {
      for place in places where [.runningForeground, .runningBackground].contains(place.state) {
        for label in names where place.buttons[label].exists {
          settle(2)
          if let name { picture(name) }
          place.buttons[label].firstMatch.tap()
          settle()
          return
        }
      }
      Thread.sleep(forTimeInterval: 0.5)
    }
    fail(
      "No button \(names)",
      places.filter { $0.state != .notRunning }.map { $0.debugDescription }
        .joined(separator: "\n"))
  }

  private func now(_ work: @escaping (SKTestSession) async throws -> Void) {
    let done = expectation(description: "The shop has changed")
    let shop = session!
    Task.detached {
      do { try await work(shop) } catch { XCTFail("\(error)") }
      done.fulfill()
    }
    wait(for: [done], timeout: 60)
  }
}
