import ComponentKit
import SwiftUI
import WordModelKit

/// The language the person speaks, on a wheel that starts at the one they have now (the phone's, the first time).
struct LanguagePage: View {

    private let languages: [Locale.Language]

    private let onContinue: (Locale.Language) -> Void

    @State private var selection: Locale.Language.ID

    /// `languages` may still be loading; `current` is always offered.
    init(languages: [Locale.Language], current: Locale.Language, onContinue: @escaping (Locale.Language) -> Void) {
        let phone = Locale.current.language
        let sameLanguage = languages.filter { $0.languageCode == current.languageCode }
        let preselected = sameLanguage.first { $0.id == current.id }
            ?? sameLanguage.first { $0.maximalIdentifier == phone.maximalIdentifier }
            ?? sameLanguage.first
        self.languages = preselected == nil ? [current] + languages : languages
        self.onContinue = onContinue
        self._selection = State(initialValue: (preselected ?? current).id)
    }

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Language.title,
            subtitle: OnboardingKitStrings.Onboarding.Language.subtitle,
            subtitleLines: 2,
        ) {
            LanguageWheel(languages: self.languages, selection: self.$selection)
                .frame(maxHeight: .infinity)
        } footer: {
            Button(OnboardingKitStrings.Onboarding.continue) {
                guard let language = self.languages.first(where: { $0.id == self.selection }) else {
                    return
                }

                self.onContinue(language)
            }
            .buttonStyle(.primary)
        }
    }

}
