import CustomDump
import Dependencies
import Foundation
import os
import SQLiteData
import Testing
import UserNotifications
import WordModelKit
@testable import RemindersKit

@Suite(.timeLimit(.minutes(1)))
struct RescheduleTests {

    private struct State {
        var pending = ["other.app.reminder": 0]
        var removed = [String]()
        var isAllowed = true
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    private var center: ReminderCenter {
        ReminderCenter(
            permission: { [state] in state.withLock { $0.isAllowed } ? .allowed : .denied },
            pendingIDs: { [state] in state.withLock { Array($0.pending.keys) } },
            remove: { [state] ids in
                state.withLock { state in
                    state.removed += ids
                    for id in ids { state.pending[id] = nil }
                }
            },
            add: self.add,
        )
    }

    private nonisolated(nonsending) func add(_ request: UNNotificationRequest) async {
        let id = request.identifier
        self.state.withLock { $0.pending[id, default: 0] += 1 }
    }

    /// Monday 2027-01-04, 08:00 UTC, with a word due and daily reminders on.
    private let now = Date(timeIntervalSince1970: 1_799_020_800 + 8 * 3600)

    private func database() throws -> any DatabaseWriter {
        let database = try withDependencies {
            try $0.bootstrapDatabase()
        } operation: {
            @Dependency(\.defaultDatabase) var database
            return database
        }
        try database.write { db in
            var settings = AppSettings.default(locale: Locale(identifier: "en"))
            settings.selectedLanguage = Locale.Language(identifier: "de")
            settings.remindersEnabled = true
            settings.newWordsPerDay = 5
            try AppSettings.upsert { settings }.execute(db)
            try Word.insert {
                Word(
                    term: "Hund",
                    translation: "dog",
                    sourceLanguage: Locale.Language(identifier: "de"),
                    targetLanguage: Locale.Language(identifier: "en"),
                    createdAt: self.now,
                )
            }.execute(db)
        }
        return database
    }

    private var reviewIDs: Set<String> {
        self.state.withLock { Set($0.pending.keys.filter { $0.hasPrefix(Reminders.identifierPrefix) }) }
    }

    @Test
    func `Reminders stay when the plan can't be read`() async throws {
        let database = try self.database()
        let reminders = Reminders(database: database, center: self.center)
        await reminders.reschedule(now: self.now)
        let planned = self.reviewIDs
        #expect(!planned.isEmpty)

        try await database.write { try $0.execute(sql: #"DROP TABLE "reviews"; DROP TABLE "words""#) }
        await reminders.reschedule(now: self.now)
        expectNoDifference(self.reviewIDs, planned)
    }

    @Test
    func `Reminders stay when the screen that asked goes away`() async throws {
        let reminders = Reminders(database: try self.database(), center: self.center)
        await reminders.reschedule(now: self.now)
        let planned = self.reviewIDs

        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await reminders.reschedule(now: self.now)
        }
        await task.value
        expectNoDifference(self.reviewIDs, planned)
    }

    @Test
    func `Only reminders that left the plan are removed`() async throws {
        let database = try self.database()
        let reminders = Reminders(database: database, center: self.center)
        await reminders.reschedule(now: self.now)
        let planned = self.reviewIDs
        await reminders.reschedule(now: self.now)
        expectNoDifference(self.state.withLock(\.removed), [])

        await reminders.reschedule(now: self.now.addingTimeInterval(86400 * 3))
        let moved = self.reviewIDs
        #expect(moved != planned)
        expectNoDifference(Set(self.state.withLock(\.removed)), planned.subtracting(moved))

        self.state.withLock { $0.isAllowed = false }
        await reminders.reschedule(now: self.now)
        expectNoDifference(self.state.withLock { Array($0.pending.keys) }, ["other.app.reminder"])
    }

}
