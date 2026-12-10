import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// The introduction: what the app does, a first word to pick, one real review, and when that word comes back.
public struct OnboardingView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @FetchAll private var words: [Word]

    @State private var model = OnboardingModel()

    @State private var languages = [Locale.Language]()

    public init() { }

    public var body: some View {
        VStack(spacing: 0) {
            Button(OnboardingKitStrings.Onboarding.skip) {
                self.model.finish()
            }
            .font(.body.weight(.medium))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
            .padding(.horizontal, 24)

            self.page
                .id(self.model.phase.step)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity),
                ))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemBackground))
        .animation(.smooth(duration: 0.35), value: self.model.phase.step)
        .task {
            self.languages = await SupportedLanguages.load()
        }
        .errorAlert(self.$model.error)
    }

    @ViewBuilder
    private var page: some View {
        switch self.model.phase {
        case .welcome:
            WelcomePage {
                self.model.start()
            }

        case .language:
            if let settings = self.settings {
                LanguagePage(languages: self.languages, current: settings.translationLanguage) { language in
                    self.model.speak(language, settings: settings, savedTerms: Set(self.words.map(\.term)))
                }
                // Starts over on the right row if the languages arrive after the page.
                .id(self.languages.count)
            }

        case .pick(let starters):
            PickPage(starters: starters) { starter in
                guard let settings = self.settings else {
                    return
                }

                Haptics.selection()
                self.model.pick(starter, settings: settings)
            }

        case .practice(let word):
            PracticePage(word: word) { grade in
                Task {
                    await self.model.answer(word, grade)
                }
            }

        case .schedule(let dates):
            SchedulePage(dates: dates) {
                Haptics.success()
                self.model.finish()
            }
        }
    }

}
