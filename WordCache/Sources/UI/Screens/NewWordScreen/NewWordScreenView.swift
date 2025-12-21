import SwiftUI
import SQLiteData
import Translation
import NavigatorUI
import Pow

struct NewWordScreenView: View {

    private let sourceLanguage: WordLanguage

    private let targetLanguage: WordLanguage

    @State private var hasTriggeredTranslation: Bool = false

    @State private var text: String = ""

    @State private var targetText: String = ""

    @FocusState private var isSourceTextFieldFocused: Bool

    @FocusState private var isTargetTextFieldFocused: Bool

    @State private var configuration: TranslationSession.Configuration?

    @State private var hasError = false

    @Dependency(\.defaultDatabase) private var database

    init(sourceLanguage: WordLanguage, targetLanguage: WordLanguage) {
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
    }

    var body: some View {
        ManagedNavigationStack { navigator in
            VStack(spacing: 0) {
                Spacer()

                ZStack(alignment: .center) {
                    VStack {
                        TextField("Input a word", text: self.$text, onCommit: {
                            self.isSourceTextFieldFocused = false

                            self.triggerTranslation()
                        })
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.01)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(UIColor.label.swiftUI)
                        .tint(UIColor.label.swiftUI)
                        .padding(.vertical, 20)
                        .focused(self.$isSourceTextFieldFocused)
                        .changeEffect(.shake(rate: .fast), value: self.hasError, isEnabled: self.hasError)

                        TextField("Translation", text: self.$targetText, onCommit: {
                            self.isTargetTextFieldFocused = false
                        })
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.01)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(UIColor.label.swiftUI)
                        .tint(UIColor.label.swiftUI)
                        .padding(.vertical, 20)
                        .focused(self.$isTargetTextFieldFocused)
                        .opacity(self.hasTriggeredTranslation ? 1 : 0)
                        .transition(.blurReplace)
                    }
                }

                Spacer()
            }
            .translationTask(self.configuration) { session in
                do {
                    self.hasError = false

                    let response = try await session.translate(self.text)

                    self.hasTriggeredTranslation = true

                    print("Translation: \(response.targetText)")

                    self.targetText = response.targetText
                } catch {
                    HapticsManager.shared.triggerNotificationFeedback(type: .error)

                    self.hasError = true

                    print("Error: \(error)")
                }
            }
            .toolbar {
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
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    Spacer()

                    ActionButton(title: "Add new Word") {
                        HapticsManager.shared.triggerNotificationFeedback(type: .success)

                        do {
                            try database.write { db in
                                try Word.insert {
                                    Word(term: self.text,
                                         translation: self.targetText,
                                         sourceLanguage: self.sourceLanguage,
                                         targetLanguage: self.targetLanguage,
                                         progress: 0,
                                         isLearning: true)
                                }.execute(db)
                            }
                        } catch {
                            HapticsManager.shared.triggerNotificationFeedback(type: .error)

                            self.hasError = true

                            print("Error: \(error)")
                        }

                        navigator.dismiss()
                    }
                    .disabled(!self.hasTriggeredTranslation)
                    .padding(.horizontal, 20)
                }
                .ignoresSafeArea(.keyboard)
            }
            .onAppear {
                self.isSourceTextFieldFocused = true
            }
        }
    }

    private func triggerTranslation() {
        guard self.configuration == nil else {
            self.configuration?.invalidate()
            return
        }

        self.configuration = .init(source: self.sourceLanguage.locale, target: self.targetLanguage.locale)
    }
}
