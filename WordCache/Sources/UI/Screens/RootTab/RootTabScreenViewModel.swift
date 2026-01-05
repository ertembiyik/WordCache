import Foundation
import Observation
import Translation
import SQLiteData

@Observable
final class RootTabScreenViewModel {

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
                    break
                }

                self.handleNewAppSettings(appSettings)
            }
        }
    }

    var showsAddNewWordSheet = false

    @ObservationIgnored
    @FetchOne(AppSettings.find(AppSettings.primaryKey))
    var appSettings: AppSettings?

    var selectedTab = RootTabItem.words

    var selectedLanguage = Locale.Language(identifier: Locale.LanguageCode.english.identifier)

    var defaultTranslationLanguage = Locale.Language(identifier: Locale.LanguageCode.russian.identifier)

    @ObservationIgnored
    private(set) var supportedLanguages: [Locale.Language] = []

    @ObservationIgnored
    let tabBarDelegateProxy = TabBarDelegateProxy()

    @ObservationIgnored
    private let languageAvailability = LanguageAvailability()

    init() {
        print("hello")

        self.tabBarDelegateProxy.shouldSelectIndex = { [weak self] index in
            HapticsManager.shared.triggerSelectionFeedback()

            guard index != RootTabItem.new.rawValue else {
                self?.showsAddNewWordSheet = true

                return false
            }

            return true
        }
    }

    func reloadAvailableLanguages() async {
        self.supportedLanguages = await self.languageAvailability.supportedLanguages.sorted(by: { lhs, rhs in
            lhs.fullDisplayName < rhs.fullDisplayName
        }).filter { $0.id != self.defaultTranslationLanguage.id }
    }

    private func handleNewAppSettings(_ appSettings: AppSettings) {
        self.selectedLanguage = appSettings.selectedLanguage
        self.defaultTranslationLanguage = appSettings.defaultTranslationLanguage
    }

}
