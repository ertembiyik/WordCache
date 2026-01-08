import Foundation
import SQLiteData

enum WordCacheDatabase {

    static func create() throws -> any DatabaseWriter {
        let configuration = Configuration()
        let database = try defaultDatabase(configuration: configuration)

        try self.migrator().migrate(database)

        return database
    }

    private static func migrator() -> DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.eraseDatabaseOnSchemaChange = true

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

        return migrator
    }

}
