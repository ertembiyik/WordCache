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

    public static func packID(for identifier: String) -> UUID? {
        let components = identifier.split(separator: ".")
        guard identifier.hasPrefix(Self.identifierPrefix), components.count == 3 else {
            return nil
        }
        return UUID(uuidString: String(components[1]))
    }

    struct Entry: Equatable, Sendable {
        let reminder: ReminderPlan.Reminder
        let subtitle: String?
        let prefix: String

        var identifier: String {
            "\(self.prefix)\(Int(self.reminder.date.timeIntervalSince1970))"
        }
    }

    static func content(for entry: Entry) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = RemindersKitStrings.Reminder.title
        if let subtitle = entry.subtitle {
            content.subtitle = subtitle
        }
        content.body = RemindersKitStrings.Reminder.body(entry.reminder.wordCount)
        content.sound = .default
        return content
    }

    private let database: any DatabaseWriter

    private let center: ReminderCenter

    public init(database: any DatabaseWriter) {
        self.init(database: database, center: .system)
    }

    init(database: any DatabaseWriter, center: ReminderCenter) {
        self.database = database
        self.center = center
    }

    public func permission() async -> Permission {
        await self.center.permission()
    }

    static func systemPermission() async -> Permission {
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

    /// Replaces the pending reminders with the plan for the coming week. Finishes even if the caller is cancelled: the
    /// screen that changed the plan may be closing.
    public func reschedule(now: Date = Date(), calendar: Calendar = .current) async {
        await Task { await self.replacePending(now: now, calendar: calendar) }.value
    }

    private func replacePending(now: Date, calendar: Calendar) async {
        guard await self.permission() == .allowed else {
            await self.removePending(except: [])
            return
        }

        let entries: [Entry]
        do {
            entries = try await self.plannedEntries(now: now, calendar: calendar)
        } catch {
            Logger.reminders.error("Couldn't plan reminders: \(error, privacy: .public)")
            return
        }

        await self.removePending(except: Set(entries.map(\.identifier)))
        // Adding a request that is already pending replaces it.
        for entry in entries {
            let content = Self.content(for: entry)
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: entry.reminder.date)
            let request = UNNotificationRequest(
                identifier: entry.identifier,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false),
            )
            do {
                try await self.center.add(request)
            } catch {
                Logger.reminders.error("Couldn't schedule a reminder: \(error, privacy: .public)")
            }
        }
    }

    private func removePending(except planned: Set<String>) async {
        let pending = await self.center.pendingIDs().filter { $0.hasPrefix(Self.identifierPrefix) }
        self.center.remove(pending.filter { !planned.contains($0) })
    }

    func plannedEntries(now: Date = Date(), calendar: Calendar = .current) async throws -> [Entry] {
        try await self.database.read { db in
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
            let daily = plan.reminders.map { Entry(
                reminder: $0,
                subtitle: nil,
                prefix: Self.identifierPrefix,
            ) }
            var entries = [Entry]()
            for pack in try WordPack.where({ $0.remindersEnabled }).fetchAll(db) {
                let words = Word.where { $0.packID.eq(pack.id) }
                let active = words.where { !$0.isArchived }
                let introductions = Review.introductions(of: words, since: calendar.startOfDay(for: now))
                let schedule = try PackReminderPlan(
                    pack: pack,
                    settings: settings,
                    dueDates: active.where { $0.memory.state.neq(MemoryState.new) }.select { $0.memory.dueAt }.fetchAll(db),
                    unstudiedCount: Word.filtered(active, stage: .new).fetchCount(db),
                    introducedToday: introductions.fetchCount(db),
                    now: now,
                    calendar: calendar,
                )
                entries += schedule.reminders.map {
                    Entry(reminder: $0, subtitle: pack.title, prefix: "\(Self.identifierPrefix)\(pack.id).")
                }
            }
            return daily + entries.sorted { $0.reminder.date < $1.reminder.date }.prefix(64 - daily.count)
        }
    }

}
