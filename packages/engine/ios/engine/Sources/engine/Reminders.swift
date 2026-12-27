import UIKit
import UserNotifications

/// Plans notices for days that Dart picks. An iPhone gives no dependable time
/// to count images while the app is closed.
class Reminders: ReminderPhoneApi {
  private let center = UNUserNotificationCenter.current()
  private let prefix = "festival-reminder-"

  func checksWhileClosed() throws -> Bool { false }

  func noticesAllowed(kind: NoticeKind) async throws -> Bool {
    switch await center.notificationSettings().authorizationStatus {
    case .authorized, .provisional, .ephemeral: return true
    default: return false
    }
  }

  func askToAllowNotices(kind: NoticeKind) async throws -> Bool {
    // After a refusal this answers without a question. No sound is asked for.
    _ = try await center.requestAuthorization(options: [.alert])
    return try await noticesAllowed(kind: kind)
  }

  func planNotices(notices: [PlannedNotice]) async throws {
    let old = await center.pendingNotificationRequests().map(\.identifier)
      .filter { $0.hasPrefix(prefix) }
    center.removePendingNotificationRequests(withIdentifiers: old)
    for notice in notices {
      let content = UNMutableNotificationContent()
      content.title = notice.title
      content.body = notice.body
      let time = DateComponents(
        calendar: Calendar(identifier: .gregorian), year: Int(notice.year),
        month: Int(notice.month), day: Int(notice.day), hour: Int(notice.hour))
      try await center.add(
        UNNotificationRequest(
          identifier: "\(prefix)\(notice.year)-\(notice.month)-\(notice.day)",
          content: content,
          trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: false)))
    }
  }

  func checkEveryDay(on: Bool) throws { throw androidOnly }

  func showNotice(kind: NoticeKind, channelName: String, title: String, body: String)
    async throws
  {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    // It waits in the list and does not light up the screen, as on Android.
    content.interruptionLevel = .passive
    // A notice that comes in the moment the person leaves was lost in 4 of 6 tries,
    // without an error. Most likely the phone still takes the app for the one in front.
    // The phone keeps the time, so the app may stop meanwhile.
    try await center.add(
      UNNotificationRequest(
        identifier: id(of: kind), content: content,
        trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)))
  }

  func removeNotice(kind: NoticeKind) throws {
    // The person may be back before it was due.
    center.removePendingNotificationRequests(withIdentifiers: [id(of: kind)])
    center.removeDeliveredNotifications(withIdentifiers: [id(of: kind)])
  }

  /// Not when the phone is locked, or while it finishes a search by itself.
  func isAppOnScreen() throws -> Bool {
    MainActor.assumeIsolated { UIApplication.shared.applicationState != .background }
  }

  private func id(of kind: NoticeKind) -> String {
    switch kind {
    case .festival: return "festival"
    case .search: return "search-finished"
    }
  }

  private var androidOnly: PigeonError {
    PigeonError(
      code: "android-only", message: "An iPhone plans its notices ahead.", details: nil)
  }
}
