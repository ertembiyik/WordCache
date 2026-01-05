import SwiftUI
import SQLiteData
import Translation
import NavigatorUI
import Pow
import UniversalGlass

struct NewWordScreenView: View {

    private enum InvalidTextField {
        case source
        case target
    }

    @State var sourceLanguage: Locale.Language

    @State var targetLanguage: Locale.Language

    @State private var sourceText: String = ""

    @State private var targetText: String = ""

    @FocusState private var isSourceTextFieldFocused: Bool

    @FocusState private var isTargetTextFieldFocused: Bool

    @State private var configuration: TranslationSession.Configuration?

    @State private var invalidTextField: InvalidTextField?

    @State private var error: Error?

    @State private var isSwapped = false

    @State private var isTranslating = false

    @Dependency(\.defaultDatabase) private var database

    private let supportedLanguages: [Locale.Language]

    init(sourceLanguage: Locale.Language,
         targetLanguage: Locale.Language,
         supportedLanguages: [Locale.Language]) {
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage

        self.supportedLanguages = supportedLanguages
    }

    var body: some View {
        ManagedNavigationStack { navigator in
            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 20) {
                    LanguageInputRow(
                        text: self.$sourceText,
                        language: self.$sourceLanguage,
                        isInvalid: Binding(get: { self.invalidTextField == .source },
                                           set: { _ in }),
                        isFocused: self.$isSourceTextFieldFocused,
                        placeholder: self.isSwapped ? WordCacheStrings.newWordScreenTranslation : WordCacheStrings.newWordScreenForeignWord,
                        supportedLanguages: self.supportedLanguages
                    ) {
                        self.invalidTextField = nil

                        guard !self.sourceText.isEmpty else {
                            HapticsManager.shared.triggerNotificationFeedback(type: .error)

                            withAnimation {
                                self.invalidTextField = .source
                            }

                            return
                        }

                        self.triggerTranslation()
                    }

                    Button {
                        HapticsManager.shared.triggerSelectionFeedback()

                        withAnimation {
                            self.isSwapped.toggle()

                            swap(&self.sourceLanguage, &self.targetLanguage)
                            swap(&self.sourceText, &self.targetText)
                        }
                    } label: {
                        Image(systemName: "arrow.swap")
                            .font(.system(size: 18, design: .rounded))
                            .foregroundStyle(.foreground)
                            .rotation3DEffect(.degrees(self.isSwapped ? 180 : 0), axis: (x: 1, y: 0, z: 0))
                    }
                    .buttonStyle(.universalGlass())

                    LanguageInputRow(
                        text: self.$targetText,
                        language: self.$targetLanguage,
                        isInvalid: Binding(get: { self.invalidTextField == .target },
                                           set: { _ in }),
                        isFocused: self.$isTargetTextFieldFocused,
                        placeholder: self.isSwapped ? WordCacheStrings.newWordScreenForeignWord : WordCacheStrings.newWordScreenTranslation,
                        supportedLanguages: self.supportedLanguages
                    ) {
                        self.invalidTextField = nil

                        guard !self.targetText.isEmpty else {
                            HapticsManager.shared.triggerNotificationFeedback(type: .error)

                            withAnimation {
                                self.invalidTextField = .target
                            }

                            return
                        }
                    }
                }
                .padding(.vertical, 20)
                .padding(.bottom, 52)

                Spacer()
            }
            .translationTask(self.configuration) { session in
                withAnimation {
                    self.isTranslating = true
                }

                defer {
                    withAnimation {
                        self.isTranslating = false
                    }
                }

                do {
                    self.invalidTextField = nil

                    let response = try await session.translate(self.sourceText)

                    self.targetText = response.targetText
                } catch {
                    HapticsManager.shared.triggerNotificationFeedback(type: .error)

                    withAnimation {
                        self.invalidTextField = .source
                    }

                    self.error = error
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(self.supportedLanguages) { language in
                            Button {
                                if self.isSwapped {
                                    self.targetLanguage = language
                                } else {
                                    self.sourceLanguage = language
                                }

                            } label: {
                                HStack {
                                    Text("\(language.fullDisplayName) \(LanguageFlags.all[language.id] ?? "🏳️")")

                                    Spacer()

                                    let selectedLanguage = self.isSwapped ? self.targetLanguage : self.sourceLanguage
                                    if selectedLanguage.id == language.id {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                            .id(language)
                        }
                    } label: {
                        let language = self.isSwapped ? self.targetLanguage : self.sourceLanguage

                        Text("\(language.displayName) \(LanguageFlags.all[language.id] ?? "🏳️")")
                            .font(.system(size: 18, design: .rounded))
                            .foregroundStyle(.foreground)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    if #available(iOS 26.0, *) {
                        Button(role: .close) {
                            navigator.dismiss()
                        }
                    } else {
                        Button {
                            navigator.dismiss()
                        } label: {
                            Image(systemName: "xmark")
                        }
                    }
                }
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    Spacer()

                    ActionButton(title: "Add new Word") {
                        HapticsManager.shared.triggerNotificationFeedback(type: .success)

                        do {
                            try self.database.write { db in
                                try Word.insert {
                                    Word(term: self.isSwapped ? self.targetText : self.sourceText,
                                         translation:self.isSwapped ? self.sourceText : self.targetText,
                                         sourceLanguage: self.isSwapped ? self.targetLanguage : self.sourceLanguage,
                                         targetLanguage: self.isSwapped ? self.sourceLanguage : self.targetLanguage,
                                         progress: 0,
                                         isLearning: true)
                                }.execute(db)
                            }
                        } catch {
                            HapticsManager.shared.triggerNotificationFeedback(type: .error)

                            self.error = error

                            print("Error: \(error)")
                        }

                        navigator.dismiss()
                    }
                    .isLoading(self.isTranslating)
                    .disabled(self.sourceText.isEmpty || self.targetText.isEmpty)
                    .padding(.horizontal, 20)
                    .containerRelativeFrame(.horizontal, alignment: .center) { len, _ in
                        len
                    }
                }
                .ignoresSafeArea(.keyboard)
            }
            .errorAlert(error: self.$error)
            .onAppear {
                self.isSourceTextFieldFocused = true
            }
        }
    }

    private func triggerTranslation() {
        self.configuration = .init(source: self.sourceLanguage, target: self.targetLanguage)
    }

}

private struct LanguageInputRow: View {

    @Binding var text: String

    @Binding var language: Locale.Language

    @Binding var isInvalid: Bool

    @FocusState.Binding var isFocused: Bool

    let placeholder: String

    let supportedLanguages: [Locale.Language]

    let onCommit: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            TextField(self.placeholder, text: self.$text, onCommit: self.onCommit)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.01)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .tint(.primary)
                .focused(self.$isFocused)
                .containerRelativeFrame(.horizontal, alignment: .center) { len, _ in
                    len * 0.7
                }
                .environment(\.locale, Locale(identifier: self.language.id))
        }
        .changeEffect(.shake(rate: .fast),
                      value: self.isInvalid,
                      isEnabled: self.isInvalid)
    }
    
}
