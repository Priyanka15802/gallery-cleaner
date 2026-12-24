import StoreKit
import StoreKitTest
import XCTest

/// Tests the pretend App Store in Pro.storekit: buying, a purchase that waits
/// for approval, what "restore" reads, and a refund. No Apple account needed.
final class ProStoreTests: XCTestCase {
  private var session: SKTestSession!

  override func setUpWithError() throws {
    let file = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .appendingPathComponent("../Runner/Pro.storekit")
      .standardizedFileURL
    session = try SKTestSession(contentsOf: file)
    session.resetToDefaultState()
    session.disableDialogs = true
    session.clearTransactions()
  }

  private func pro() async throws -> Product {
    let products = try await Product.products(for: ["pro_lifetime"])
    return try XCTUnwrap(products.first)
  }

  private func hasPro() async -> Bool {
    for await entitlement in Transaction.currentEntitlements {
      if case .verified(let transaction) = entitlement,
        transaction.productID == "pro_lifetime"
      {
        return true
      }
    }
    return false
  }

  func testBuyingIsPermanentUntilRefunded() async throws {
    let product = try await pro()
    XCTAssertEqual(product.type, .nonConsumable)
    guard case .success(let result) = try await product.purchase(),
      case .verified(let transaction) = result
    else { return XCTFail("The purchase did not succeed") }
    await transaction.finish()
    let bought = await hasPro()
    XCTAssertTrue(bought)

    try session.refundTransaction(identifier: UInt(transaction.id))
    try await Task.sleep(nanoseconds: 1_000_000_000)
    let kept = await hasPro()
    XCTAssertFalse(kept)
  }

  func testAPurchaseCanWaitForApproval() async throws {
    session.askToBuyEnabled = true
    let result = try await pro().purchase()
    guard case .pending = result else { return XCTFail("It did not wait") }
    let early = await hasPro()
    XCTAssertFalse(early)

    let waiting = try XCTUnwrap(session.allTransactions().first)
    try session.approveAskToBuyTransaction(identifier: waiting.identifier)
    try await Task.sleep(nanoseconds: 1_000_000_000)
    let approved = await hasPro()
    XCTAssertTrue(approved)
  }
}
