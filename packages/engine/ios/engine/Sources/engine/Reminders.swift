import UserNotifications

/// Plans notices for days that Dart picks. An iPhone gives no dependable time
/// to count images while the app is closed.
class Reminders: ReminderPhoneApi {
  private let center = UNUserNotificationCenter.current()
  private let prefix = "festival-reminder-"

  func checksWhileClosed() throws -> Bool { false }

  func noticesAllowed() async throws -> Bool {
    switch await center.notificationSettings().authorizationStatus {
    case .authorized, .provisional, .ephemeral: return true
    default: return false
    }
  }

  func askToAllowNotices() async throws -> Bool {
    // After a refusal this answers without a question. No sound is asked for.
    _ = try await center.requestAuthorization(options: [.alert])
    return try await noticesAllowed()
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

  func showNotice(channelName: String, title: String, body: String) throws { throw androidOnly }

  private var androidOnly: PigeonError {
    PigeonError(
      code: "android-only", message: "An iPhone plans its notices ahead.", details: nil)
  }
}
