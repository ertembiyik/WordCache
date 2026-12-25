import UserNotifications

/// The system's notification centre, as far as `Reminders` uses it.
struct ReminderCenter: Sendable {

    static let system = Self(
        permission: { await Reminders.systemPermission() },
        pendingIDs: { await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier) },
        remove: { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: $0) },
        add: { try await UNUserNotificationCenter.current().add($0) },
    )

    let permission: @Sendable () async -> Reminders.Permission

    let pendingIDs: @Sendable () async -> [String]

    let remove: @Sendable ([String]) -> Void

    let add: @Sendable (UNNotificationRequest) async throws -> Void

}
