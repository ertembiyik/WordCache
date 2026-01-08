import Dependencies
import NavigatorUI
import SQLiteData
import SwiftUI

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

    @State @FetchOne(AppSettings.find(AppSettings.primaryKey)) private var appSettings: AppSettings?

    @State private var error: Error?

    @State private var sessionWords: [Word] = []

    @State private var sessionScore = 0

    @State private var sessionTotal = 0

    @State private var isSessionComplete = false

    @State private var sessionMessage = ""

    @State private var hasAppeared = false

    @Dependency(\.defaultDatabase) private var database

    var body: some View {
        ManagedNavigationStack { navigator in
            VStack(spacing: 0) {
                if self.words.isEmpty {
                    ContentUnavailableView(
                        "No words yet",
                        systemImage: "doc.append",
                        description: Text(
                            "Try adding a word by tapping a button below"
                        )
                    )
                } else if self.isSessionComplete {
                    LearnSessionSummaryView(
                        score: self.sessionScore,
                        total: self.sessionTotal,
                        message: self.sessionMessage
                    ) {
                        self.startNewSession(with: self.words)
                    }
                } else {
                    CardSwipeView(items: self.sessionWords, content: { word, _, _ in
                        CardContentView(word: word)
                    })
                    .onSwipeEnd { word, direction in
                        self.handleSwipeEnd(word: word, direction: direction)
                    }
                    .onNoMoreCardsLeft {
                        self.finishSession()
                    }
                    .onThresholdPassed {
                        self.handleThresholdPassed()
                    }
                    .padding(.bottom, 20)
                }
            }
            .toolbar {
                ToolbarItem {
                    LanguageSelectionToolbarView(
                        selectedLanguage: self.$selectedLanguage,
                        defaultTranslationLanguage: self.$defaultTranslationLanguage,
                        supportedLanguages: self.supportedLanguages,
                        error: self.$error
                    )
                }

                ToolbarSpacer(.fixed)

                ToolbarItem {
                    Button {
                        navigator.navigate(to: LearnScreenDestinations.settings)
                    } label: {
                        Image(systemName: "gear")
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
            .navigationAutoReceive(LearnScreenDestinations.self)
        }
    }

    private func handleThresholdPassed() {
        HapticsManager.shared.triggerSelectionFeedback()
    }

    private func handleSwipeEnd(
        word: Word,
        direction: CardSwipeView<Word, CardContentView>.CardSwipeDirection
    ) {
        guard direction == .right else {
            return
        }

        self.sessionScore += 1

        let updatedProgress = min(1.0, word.progress + self.progressStep)
        let shouldArchive = updatedProgress >= 1.0

        let updatedWord = Word(
            id: word.id,
            term: word.term,
            translation: word.translation,
            sourceLanguage: word.sourceLanguage,
            targetLanguage: word.targetLanguage,
            progress: updatedProgress,
            isLearning: !shouldArchive,
            createdAt: word.createdAt,
            updatedAt: Date().timeIntervalSince1970
        )

        do {
            try self.persistWordProgress(updatedWord)
        } catch {
            self.error = error
        }
    }

    private func startNewSession(with words: [Word]) {
        let selectedWords = Array(words.shuffled().prefix(self.sessionLimit))
        self.sessionWords = selectedWords
        self.sessionTotal = selectedWords.count
        self.sessionScore = 0
        self.sessionMessage = ""

        withAnimation {
            self.isSessionComplete = false
        }
    }

    private func finishSession() {
        guard self.sessionTotal > 0 else {
            return
        }

        self.sessionMessage = self.supportMessage(
            score: self.sessionScore,
            total: self.sessionTotal
        )

        withAnimation {
            self.isSessionComplete = true
        }
    }

    private func supportMessage(score: Int, total: Int) -> String {
        guard total > 0 else {
            return "Ready when you are."
        }

        let ratio = Double(score) / Double(total)
        let messages: [String]

        switch ratio {
        case 1.0:
            messages = [
                "Great job!",
                "Perfect score!",
                "Flawless round!"
            ]
        case 0.7...:
            messages = [
                "Nice work!",
                "Strong round!",
                "Keep it going!"
            ]
        case 0.4..<0.7:
            messages = [
                "Good effort!",
                "Keep practicing!",
                "You are getting there!"
            ]
        default:
            messages = [
                "Study the words, come back and rush it!",
                "Keep going, you can do it!",
                "Every round makes you better!"
            ]
        }

        return messages.randomElement() ?? "Nice effort!"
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

            guard !self.hasAppeared else {
                return
            }

            self.hasAppeared = true

            self.startNewSession(with: self.words)
        } catch {
            self.error = error
        }
    }

    private func persistWordProgress(_ word: Word) throws {
        try self.database.write { db in
            try Word.upsert {
                word
            }
            .execute(db)
        }
    }

    private var progressStep: Double {
        1.0 / Double(max(self.learningStepsRequired, 1))
    }

    private var learningStepsRequired: Int {
        self.appSettings?.swipesToLearn ?? AppSettings.defaultSwipesToLearn
    }

    private var sessionLimit: Int {
        self.appSettings?.maxSwipeSessionCards ?? AppSettings.defaultMaxSwipeSessionCards
    }

}
