import Dependencies
import Foundation
import Observation
import SQLiteData
import Translation

@MainActor
@Observable
final class SettingsScreenViewModel {

    var supportedLanguages: [Locale.Language] = []

    var defaultTranslationLanguage = Locale.Language(identifier: Locale.LanguageCode.russian.identifier)

    var maxSwipeSessionCards = AppSettings.defaultMaxSwipeSessionCards

    var swipesToLearn = AppSettings.defaultSwipesToLearn

    var error: Error?

    @ObservationIgnored
    @Dependency(\.defaultDatabase) private var database

    @ObservationIgnored
    @FetchOne(AppSettings.find(AppSettings.primaryKey))
    private var appSettings: AppSettings?

    @ObservationIgnored
    private let languageAvailability = LanguageAvailability()

    @ObservationIgnored
    var appSettingsObserveTask: Task<Void, Never> {
        Task { [weak self] in
            let appSettingsSequence = Observations<AppSettings?, Never> { [weak self] in
                guard let self else {
                    return nil
                }

                return self.appSettings
            }

            for await appSettings in appSettingsSequence {
                guard let self, let appSettings else {
                    continue
                }

                self.applyAppSettings(appSettings)
            }
        }
    }

    func load() async {
        await self.reloadSupportedLanguages()

        if let appSettings = self.appSettings {
            self.applyAppSettings(appSettings)
        }
    }

    func reloadSupportedLanguages() async {
        self.supportedLanguages = await self.languageAvailability.supportedLanguages.sorted(by: { lhs, rhs in
            lhs.fullDisplayName < rhs.fullDisplayName
        })
    }

    func updateDefaultTranslationLanguage(_ language: Locale.Language) async {
        guard language.id != self.defaultTranslationLanguage.id else {
            return
        }

        self.defaultTranslationLanguage = language

        do {
            try self.persistAppSettings(
                selectedLanguageIdentifier: self.selectedLanguageIdentifier,
                defaultTranslationLanguageIdentifier: language.id,
                maxSwipeSessionCards: self.maxSwipeSessionCards,
                swipesToLearn: self.swipesToLearn
            )
        } catch {
            self.error = error
            return
        }
    }

    func updateMaxSwipeSessionCards(_ value: Int) {
        let clampedValue = min(max(value, self.minSwipeSessionCards), self.maxSwipeSessionCardsLimit)
        guard clampedValue != self.maxSwipeSessionCards else {
            return
        }

        self.maxSwipeSessionCards = clampedValue

        do {
            try self.persistAppSettings(
                selectedLanguageIdentifier: self.selectedLanguageIdentifier,
                defaultTranslationLanguageIdentifier: self.defaultTranslationLanguage.id,
                maxSwipeSessionCards: clampedValue,
                swipesToLearn: self.swipesToLearn
            )
        } catch {
            self.error = error
        }
    }

    func updateSwipesToLearn(_ value: Int) {
        let clampedValue = min(max(value, self.minSwipesToLearn), self.maxSwipesToLearnLimit)
        guard clampedValue != self.swipesToLearn else {
            return
        }

        self.swipesToLearn = clampedValue

        do {
            try self.persistAppSettings(
                selectedLanguageIdentifier: self.selectedLanguageIdentifier,
                defaultTranslationLanguageIdentifier: self.defaultTranslationLanguage.id,
                maxSwipeSessionCards: self.maxSwipeSessionCards,
                swipesToLearn: clampedValue
            )
        } catch {
            self.error = error
        }
    }

    private func applyAppSettings(_ appSettings: AppSettings) {
        self.defaultTranslationLanguage = appSettings.defaultTranslationLanguage
        self.maxSwipeSessionCards = appSettings.maxSwipeSessionCards
        self.swipesToLearn = appSettings.swipesToLearn
    }

    private func persistAppSettings(
        selectedLanguageIdentifier: String,
        defaultTranslationLanguageIdentifier: String,
        maxSwipeSessionCards: Int,
        swipesToLearn: Int
    ) throws {
        try self.database.write { db in
            try AppSettings.upsert {
                AppSettings(
                    selectedLanguageIdentifier: selectedLanguageIdentifier,
                    defaultTranslationLanguageIdentifier: defaultTranslationLanguageIdentifier,
                    maxSwipeSessionCards: maxSwipeSessionCards,
                    swipesToLearn: swipesToLearn
                )
            }
            .execute(db)
        }
    }

    private var selectedLanguageIdentifier: String {
        self.appSettings?.selectedLanguageIdentifier
            ?? Locale.LanguageCode.english.identifier
    }

    private var minSwipeSessionCards: Int {
        1
    }

    private var maxSwipeSessionCardsLimit: Int {
        50
    }

    private var minSwipesToLearn: Int {
        1
    }

    private var maxSwipesToLearnLimit: Int {
        10
    }

}
