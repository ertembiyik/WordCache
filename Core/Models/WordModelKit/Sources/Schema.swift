public import Dependencies
import FactoryKit
import Foundation
import OSLog
import SQLiteData

extension DependencyValues {

    /// Opens the app's database (in memory under tests and previews), migrates it, makes sure the settings row exists
    /// and, unless iCloud Sync is off in Settings, starts syncing packs, visibility, words, examples and reviews with the person's private iCloud database.
    public mutating func bootstrapDatabase() throws {
        var configuration = Configuration()
        #if DEBUG
        configuration.prepareDatabase { [context] db in
            db.trace(options: .profile) {
                guard context == .live, !SyncEngine.isSynchronizing, !$0.expandedDescription.hasPrefix("--") else {
                    return
                }

                Logger.database.debug("\($0.expandedDescription, privacy: .private)")
            }
        }
        #endif
        let database = try SQLiteData.defaultDatabase(configuration: configuration)
        try Schema.migrator().migrate(database)
        let settings = try database.write { db in
            if let settings = try AppSettings.find().fetchOne(db) {
                return settings
            }

            let settings = AppSettings.default(locale: .current)
            try AppSettings.insert { settings }.execute(db)
            return settings
        }
        self.defaultDatabase = database
        do {
            let syncEngine = try Schema.syncEngine(for: database, startImmediately: settings.iCloudSyncEnabled ? nil : false)
            self.defaultSyncEngine = syncEngine
            Container.shared.syncEngine.register { syncEngine }
        } catch {
            // A build without the iCloud entitlement (a contributor's own signing) runs without sync.
            Logger.database.error("iCloud sync is off: \(error, privacy: .public)")
        }
    }

}

enum Schema {

    /// Packs, visibility, words, examples and reviews sync; `AppSettings` stays on the device: a new install's default row would count as
    /// the newest edit and overwrite the person's settings everywhere.
    static func syncEngine(for database: any DatabaseWriter, startImmediately: Bool? = nil) throws -> SyncEngine {
        try SyncEngine(
            for: database,
            tables: Word.self,
            Review.self,
            WordExample.self,
            WordPack.self,
            PackVisibility.self,
            startImmediately: startImmediately,
        )
    }

    static func migrator() -> DatabaseMigrator {
        var migrator = DatabaseMigrator()

        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif
        migrator.registerMigration("Create tables") { db in
            try #sql(
                """
                CREATE TABLE "words" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "term" TEXT NOT NULL,
                  "translation" TEXT NOT NULL,
                  "sourceLanguage" TEXT NOT NULL,
                  "targetLanguage" TEXT NOT NULL,
                  "progress" REAL NOT NULL DEFAULT 0,
                  "isLearning" INTEGER NOT NULL DEFAULT 1,
                  "createdAt" REAL NOT NULL DEFAULT (CAST(strftime('%s','now') AS REAL)),
                  "updatedAt" REAL NOT NULL DEFAULT (CAST(strftime('%s','now') AS REAL))
                ) STRICT
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add app settings") { db in
            try #sql(
                """
                CREATE TABLE "appSettings" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "selectedLanguageIdentifier" TEXT NOT NULL,
                  "defaultTranslationLanguageIdentifier" TEXT NOT NULL
                ) STRICT
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add learning settings") { db in
            try #sql(
                """
                ALTER TABLE "appSettings"
                ADD COLUMN "maxSwipeSessionCards" INTEGER NOT NULL DEFAULT 10
                """
            )
            .execute(db)

            try #sql(
                """
                ALTER TABLE "appSettings"
                ADD COLUMN "swipesToLearn" INTEGER NOT NULL DEFAULT 5
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add spaced repetition") { db in
            for statement in self.spacedRepetitionStatements {
                try db.execute(sql: statement)
            }
        }

        migrator.registerMigration("Remove say words aloud") { db in
            try #sql(
                """
                ALTER TABLE "appSettings" DROP COLUMN "speaksAutomatically"
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add mastery dates and the introduction") { db in
            try #sql(
                """
                ALTER TABLE "words" ADD COLUMN "masteredAt" REAL
                """
            )
            .execute(db)

            try #sql(
                """
                UPDATE "words" SET "masteredAt" = "lastReviewedAt"
                WHERE "state" = \(raw: MemoryState.review.rawValue) AND "stability" >= \(raw: Memory.masteredStability)
                """
            )
            .execute(db)

            try #sql(
                """
                ALTER TABLE "appSettings" ADD COLUMN "hasSeenOnboarding" INTEGER NOT NULL DEFAULT 0
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Use language codes for the first version's language names") { db in
            for (table, column) in [
                ("words", "sourceLanguage"),
                ("words", "targetLanguage"),
                ("appSettings", "selectedLanguage"),
                ("appSettings", "translationLanguage"),
            ] {
                try db.execute(sql: """
                    UPDATE "\(table)" SET "\(column)" = CASE lower("\(column)")
                      WHEN 'english' THEN 'en' WHEN 'spanish' THEN 'es' WHEN 'french' THEN 'fr' WHEN 'russian' THEN 'ru'
                    END
                    WHERE lower("\(column)") IN ('english', 'spanish', 'french', 'russian')
                    """)
            }
        }

        migrator.registerMigration("Add the iCloud sync setting") { db in
            try #sql(
                """
                ALTER TABLE "appSettings" ADD COLUMN "iCloudSyncEnabled" INTEGER NOT NULL DEFAULT 1
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add the appearance setting") { db in
            try #sql(
                """
                ALTER TABLE "appSettings" ADD COLUMN "appearance" TEXT NOT NULL DEFAULT 'system'
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add example sentences") { db in
            try db.execute(sql: """
                CREATE TABLE "examples" (
                  "wordID" TEXT PRIMARY KEY NOT NULL REFERENCES "words"("id") ON DELETE CASCADE,
                  "sentence" TEXT,
                  "translation" TEXT,
                  "source" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT 'generated',
                  "createdAt" REAL NOT NULL ON CONFLICT REPLACE DEFAULT 0
                ) STRICT;
                CREATE TABLE "exampleAttempts" (
                  "wordID" TEXT PRIMARY KEY NOT NULL REFERENCES "words"("id") ON DELETE CASCADE,
                  "state" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT 'failed'
                ) STRICT;
                ALTER TABLE "appSettings" ADD COLUMN "exampleSentencesEnabled" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 1;
                """)
        }

        migrator.registerMigration("Add word packs") { db in
            try db.execute(sql: """
                CREATE TABLE "packs" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "title" TEXT NOT NULL,
                  "author" TEXT,
                  "learn" TEXT NOT NULL,
                  "speak" TEXT NOT NULL,
                  "firstTime" TEXT,
                  "secondTime" TEXT,
                  "remindersEnabled" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
                  "origin" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT 'own',
                  "starterKey" TEXT,
                  "shareID" TEXT,
                  "deleteToken" TEXT,
                  "createdAt" REAL NOT NULL ON CONFLICT REPLACE DEFAULT 0
                ) STRICT;
                ALTER TABLE "words" ADD COLUMN "packID" TEXT;
                CREATE INDEX "words_packID" ON "words" ("packID");
                ALTER TABLE "appSettings" ADD COLUMN "showPackWords" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 1;
                CREATE TABLE "packVisibility" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "show" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 1
                ) STRICT;
                """)
        }

        migrator.registerMigration("Add pack covers") { db in
            try db.execute(sql: """
                ALTER TABLE "packs" ADD COLUMN "color" TEXT;
                ALTER TABLE "packs" ADD COLUMN "icon" TEXT;
                """)
        }

        return migrator
    }

    /// Words keep their text and languages and start over as new: the old swipe counter has no FSRS equivalent.
    private static let spacedRepetitionStatements = [
        #"ALTER TABLE "words" RENAME COLUMN "isLearning" TO "isArchived""#,
        #"UPDATE "words" SET "isArchived" = NOT "isArchived""#,
        #"ALTER TABLE "words" DROP COLUMN "progress""#,
        #"ALTER TABLE "words" ADD COLUMN "state" INTEGER NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "dueAt" REAL NOT NULL DEFAULT 0"#,
        #"UPDATE "words" SET "dueAt" = "createdAt""#,
        #"ALTER TABLE "words" ADD COLUMN "stability" REAL NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "difficulty" REAL NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "elapsedDays" REAL NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "scheduledDays" REAL NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "learningSteps" INTEGER NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "reps" INTEGER NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "lapses" INTEGER NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "words" ADD COLUMN "lastReviewedAt" REAL"#,
        #"CREATE INDEX "words_due" ON "words" ("sourceLanguage", "isArchived", "dueAt")"#,
        """
        CREATE TABLE "reviews" (
          "id" TEXT PRIMARY KEY NOT NULL,
          "wordID" TEXT NOT NULL REFERENCES "words"("id") ON DELETE CASCADE,
          "grade" INTEGER NOT NULL,
          "stateBefore" INTEGER NOT NULL,
          "reviewedAt" REAL NOT NULL,
          "elapsedDays" REAL NOT NULL,
          "scheduledDays" REAL NOT NULL
        ) STRICT
        """,
        #"CREATE INDEX "reviews_reviewedAt" ON "reviews" ("reviewedAt")"#,
        #"CREATE INDEX "reviews_wordID" ON "reviews" ("wordID")"#,
        #"ALTER TABLE "appSettings" RENAME COLUMN "selectedLanguageIdentifier" TO "selectedLanguage""#,
        #"ALTER TABLE "appSettings" RENAME COLUMN "defaultTranslationLanguageIdentifier" TO "translationLanguage""#,
        #"ALTER TABLE "appSettings" RENAME COLUMN "maxSwipeSessionCards" TO "cardsPerSession""#,
        #"UPDATE "appSettings" SET "cardsPerSession" = MAX("cardsPerSession", 5)"#,
        #"ALTER TABLE "appSettings" DROP COLUMN "swipesToLearn""#,
        #"ALTER TABLE "appSettings" ADD COLUMN "newWordsPerDay" INTEGER NOT NULL DEFAULT 10"#,
        #"ALTER TABLE "appSettings" ADD COLUMN "speaksAutomatically" INTEGER NOT NULL DEFAULT 1"#,
        #"ALTER TABLE "appSettings" ADD COLUMN "remindersEnabled" INTEGER NOT NULL DEFAULT 0"#,
        #"ALTER TABLE "appSettings" ADD COLUMN "reminderMinute" INTEGER NOT NULL DEFAULT 1140"#,
        #"ALTER TABLE "appSettings" ADD COLUMN "reminderWeekdays" INTEGER NOT NULL DEFAULT 127"#,
    ]

}
