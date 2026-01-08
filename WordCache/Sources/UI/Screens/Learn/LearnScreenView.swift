import Dependencies
import NavigatorUI
import SQLiteData
import SwiftUI
import SwiftUIIntrospect

struct LearnScreenView: View {

    private struct CardContentView: View {

        let word: Word

        @State private var progress = 0.0

        @State private var isFlipped = false

        var body: some View {
            KeyframeAnimator(initialValue: self.progress,
                             trigger: self.isFlipped) { progress in
                ZStack {
                    let isFrontVisible = progress <= 0.5

                    CardSideView(text: self.word.term)
                        .opacity(isFrontVisible ? 1 : 0)

                    CardSideView(text: self.word.translation)
                        .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                        .opacity(isFrontVisible ? 0 : 1)
                }
                .rotation3DEffect(.degrees(progress * 180), axis: (0, 1, 0), perspective: 0.8)
                .onTapGesture {
                    self.handleCardTap()
                }
            } keyframes: { value in
                SpringKeyframe(abs(value - 1), duration: 0.6, spring: .bouncy)
            }
        }

        private func handleCardTap() {
            HapticsManager.shared.triggerSelectionFeedback()

            self.progress = self.isFlipped ? 1.0 : 0
            self.isFlipped.toggle()
        }
    }

    private struct CardSideView: View {

        let text: String

        var body: some View {
            RoundedRectangle(cornerRadius: 20)
                .fill(UIColor.secondarySystemGroupedBackground.swiftUI)
                .containerRelativeFrame([.horizontal, .vertical], alignment: .center) { length, _ in
                    return length - 20 * 2
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(.separator.opacity(0.5), lineWidth: 2)
                )
                .overlay {
                    Text(self.text)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.01)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
        }

    }

    @Binding var selectedLanguage: Locale.Language

    @Binding var defaultTranslationLanguage: Locale.Language

    let supportedLanguages: [Locale.Language]

    @State @FetchAll private var words: [Word] = []

    @State private var error: Error?

    @Dependency(\.defaultDatabase) private var database

    var body: some View {
        ManagedNavigationStack { _ in
            CardSwipeView(items: self.words, content: { word, _, _ in
                CardContentView(word: word)
            })
            .onThresholdPassed {
                self.handleThresholdPassed()
            }
            .padding(.bottom, 20)
            .overlay {
                ContentUnavailableView(
                    "No words yet",
                    systemImage: "doc.append",
                    description: Text(
                        "Try adding a word by tapping a button below"
                    )
                )
                .opacity(self.words.isEmpty ? 1 : 0)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(self.supportedLanguages) { language in
                            Button {
                                self.handleLanguageSelection(language)
                            } label: {
                                HStack {
                                    Text(
                                        "\(language.fullDisplayName) \(LanguageFlags.all[language.id] ?? "🏳️")"
                                    )

                                    Spacer()

                                    if self.selectedLanguage.id == language.id {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "globe")
                    }
                }
            }
            .navigationTitle(
                "\(self.selectedLanguage.displayName) \(LanguageFlags.all[self.selectedLanguage.id] ?? "🏳️")"
            )
            .toolbarTitleDisplayMode(.inlineLarge)
            .task(id: self.selectedLanguage.id) {
                await self.loadWords()
            }
            .errorAlert(error: self.$error)
        }
    }

    private func handleThresholdPassed() {
        HapticsManager.shared.triggerSelectionFeedback()
    }

    private func handleLanguageSelection(_ language: Locale.Language) {
        do {
            try self.persistAppSettings(
                selected: language,
                translation: self.defaultTranslationLanguage
            )

            self.selectedLanguage = language
        } catch {
            self.error = error
        }
    }

    private func loadWords() async {
        do {
            try await self.$words.wrappedValue.load(
                Word
                    .where(\.isLearning)
                    .and(
                        Word.where {
                            $0.sourceLanguage.eq(self.selectedLanguage)
                        }
                    )
                    .order { $0.createdAt.desc() }
            )
        } catch {
            self.error = error
        }
    }

    private func persistAppSettings(
        selected: Locale.Language,
        translation: Locale.Language
    ) throws {
        try self.database.write { db in
            try AppSettings.upsert {
                AppSettings(
                    selectedLanguageIdentifier: selected.id,
                    defaultTranslationLanguageIdentifier: translation.id
                )
            }
            .execute(db)
        }
    }

}
