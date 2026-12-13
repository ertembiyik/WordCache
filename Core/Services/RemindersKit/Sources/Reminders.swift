public import Foundation
import OSLog
public import SQLiteData
import UserNotifications
import WordModelKit

/// Local review reminders: computed from the database and replaced whole on every change.
public struct Reminders: Sendable {

    public enum Permission: Sendable {
        case notAsked
        case allowed
        case denied
    }

    /// Identifies WordCache's reminders among pending notifications and in taps.
    public static let identifierPrefix = "review."

    private let database: any DatabaseWriter

    public init(database: any DatabaseWriter) {
        self.database = database
    }

    public func permission() async -> Permission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined:
            .notAsked
        case .denied:
            .denied
        case .authorized, .provisional, .ephemeral:
            .allowed
        @unknown default:
            .denied
        }
    }

    /// Asks once; afterwards the answer is in Settings.
    public func requestPermission() async -> Permission {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            Logger.reminders.notice("Notification permission request failed: \(error, privacy: .public)")
        }
        return await self.permission()
    }

    /// Replaces the pending reminders with the plan for the coming week.
    public func reschedule(now: Date = Date(), calendar: Calendar = .current) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)

        guard await self.permission() == .allowed else {
            return
        }

        let plan: ReminderPlan
        let language: Locale.Language
        do {
            (plan, language) = try await self.database.read { db in
                let settings = try AppSettings.find().fetchOne(db) ?? AppSettings.default(locale: .current)
                let language = settings.selectedLanguage
                let dueDates = try Word.practice(in: language)
                    .where { $0.memory.state.neq(MemoryState.new) }
                    .select { $0.memory.dueAt }
                    .fetchAll(db)
                let unstudied = try Word.filtered(Word.practice(in: language), stage: .new).fetchCount(db)
                let plan = ReminderPlan(
                    settings: settings,
                    dueDates: dueDates,
                    unstudiedCount: unstudied,
                    now: now,
                    calendar: calendar,
                )
                return (plan, language)
            }
        } catch {
            Logger.reminders.error("Couldn't plan reminders: \(error, privacy: .public)")
            return
        }

        for reminder in plan.reminders {
            let content = UNMutableNotificationContent()
            content.title = RemindersKitStrings.Reminder.title
            content.subtitle = language.titleWithFlag
            content.body = RemindersKitStrings.Reminder.body(reminder.wordCount)
            content.sound = .default
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let request = UNNotificationRequest(
                identifier: "\(Self.identifierPrefix)\(Int(reminder.date.timeIntervalSince1970))",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false),
            )
            do {
                try await center.add(request)
            } catch {
                Logger.reminders.error("Couldn't schedule a reminder: \(error, privacy: .public)")
            }
        }
    }

}
