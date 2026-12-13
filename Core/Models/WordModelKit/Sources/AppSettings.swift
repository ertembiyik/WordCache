public import Foundation
public import SQLiteData

/// The app's one settings row; `bootstrapDatabase()` creates it, so it always exists.
@Table("appSettings")
public struct AppSettings: Identifiable, Equatable, Sendable {

    public static let id = "main"

    public static let cardsPerSessionRange = 5...50

    public static let newWordsPerDayRange = 0...50

    @Column(primaryKey: true) public let id: String

    /// The language being learned: the Words and Learn tabs show its words.
    public var selectedLanguage: Locale.Language

    /// The language words are translated into.
    public var translationLanguage: Locale.Language

    public var cardsPerSession: Int

    public var newWordsPerDay: Int

    public var remindersEnabled: Bool

    /// Minutes after midnight, local time.
    public var reminderMinute: Int

    public var reminderWeekdays: Weekdays

    /// False until the introduction has been finished or skipped; Settings sets it back to replay it.
    public var hasSeenOnboarding: Bool

    /// Off stops syncing on this device; what's already here and in iCloud stays.
    public var iCloudSyncEnabled: Bool

    public var showPackWords = true

    public var exampleSentencesEnabled = true

    public var appearance: Appearance

    public init(id: String = Self.id,
                selectedLanguage: Locale.Language,
                translationLanguage: Locale.Language,
                cardsPerSession: Int = 20,
                newWordsPerDay: Int = 10,
                remindersEnabled: Bool = false,
                reminderMinute: Int = 20 * 60,
                reminderWeekdays: Weekdays = .all,
                hasSeenOnboarding: Bool = false,
                iCloudSyncEnabled: Bool = true,
                appearance: Appearance = .system) {
        self.id = id
        self.selectedLanguage = selectedLanguage
        self.translationLanguage = translationLanguage
        self.cardsPerSession = cardsPerSession
        self.newWordsPerDay = newWordsPerDay
        self.remindersEnabled = remindersEnabled
        self.reminderMinute = reminderMinute
        self.reminderWeekdays = reminderWeekdays
        self.hasSeenOnboarding = hasSeenOnboarding
        self.iCloudSyncEnabled = iCloudSyncEnabled
        self.appearance = appearance
    }

    public static func find() -> Where<AppSettings> {
        Self.where { $0.id.eq(Self.id) }
    }

}
