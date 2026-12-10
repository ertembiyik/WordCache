import ComponentKit
import SwiftUI
import WordModelKit

/// A question answered on a wheel of languages.
struct LanguagePage: View {

    private let title: String

    private let subtitle: String

    private let languages: [Locale.Language]

    private let onContinue: (Locale.Language) -> Void

    @State private var selection: Locale.Language.ID

    init(title: String,
         subtitle: String,
         languages: [Locale.Language],
         preselected: Locale.Language,
         onContinue: @escaping (Locale.Language) -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.languages = languages
        self.onContinue = onContinue
        self._selection = State(initialValue: preselected.id)
    }

    var body: some View {
        OnboardingPage(title: self.title, subtitle: self.subtitle, subtitleLines: 2) {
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
