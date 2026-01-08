import SwiftUI
import NavigatorUI
import SQLiteData
import CoreMotion
import Dependencies

struct WordsListScreenView: View {

    @Binding var selectedLanguage: Locale.Language

    @Binding var defaultTranslationLanguage: Locale.Language

    let supportedLanguages: [Locale.Language]

    @State @FetchAll private var words: [Word] = []

    @State @FetchAll private var archivedWords: [Word] = []

    @State private var showsSettingsModal = false

    @State private var isTranslationSpoilerOn = true

    @State private var wasFaceDown = false

    @State private var motionManager = CMMotionManager()

    @State private var error: Error?

    @Dependency(\.defaultDatabase) private var database

    var body: some View {
        ManagedNavigationStack { navigator in
            List {
                if !self.archivedWords.isEmpty {
                    Section {
                        Button {
                            navigator.navigate(to: WordsListScreenDestinations.archive(selectedLanguage: self.selectedLanguage))
                        } label: {
                            HStack {
                                Text("Archived words")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))

                                Spacer()

                                Text("\(self.archivedWords.count)")
                                    .font(.system(size: 14, weight: .regular, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                ForEach(self.words) { word in
                    WordListCellView(word: word, isTranslationSpoilerOn: self.isTranslationSpoilerOn)
                }
                .onDelete { indexSet in
                    self.deleteItems(offsets: indexSet)
                }
            }
            .scrollIndicators(.hidden)
            .overlay {
                ContentUnavailableView("No words yet",
                                       systemImage: "doc.append",
                                       description: Text("Try adding a word by tapping a button below"))
                    .opacity(self.words.isEmpty && self.archivedWords.isEmpty ? 1 : 0)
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
                        navigator.navigate(to: WordsListScreenDestinations.settings)
                    } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .navigationTitle("\(self.selectedLanguage.displayName) \(LanguageFlags.all[self.selectedLanguage.id] ?? "🏳️")")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task(id: self.selectedLanguage.id) {
                await self.loadWords()
            }
            .onAppear {
                self.startFlipDetection()
            }
            .onDisappear {
                self.stopFlipDetection()
            }
            .errorAlert(error: self.$error)
            .navigationAutoReceive(WordsListScreenDestinations.self)
        }
    }

    private func loadWords() async {
        do {
            try await self.$words.wrappedValue.load(
                Word
                    .where(\.isLearning)
                    .and(Word.where { $0.sourceLanguage.eq(self.selectedLanguage) })
                    .order { $0.createdAt.desc() }
            )

            try await self.$archivedWords.wrappedValue.load(
                Word
                    .where { $0.isLearning.eq(false) }
                    .and(Word.where { $0.sourceLanguage.eq(self.selectedLanguage) })
                    .order { $0.updatedAt.desc() }
            )
        } catch {
            self.error = error
        }
    }

    private func startFlipDetection() {
        guard self.motionManager.isDeviceMotionAvailable else {
            return
        }

        guard !self.motionManager.isDeviceMotionActive else {
            return
        }

        self.motionManager.deviceMotionUpdateInterval = 0.2
        self.motionManager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let motion else {
                return
            }

            let zAxis = motion.gravity.z
            let isFaceDown = zAxis > 0.8
            let isFaceUp = zAxis < -0.3
            if isFaceDown {
                self.wasFaceDown = true
                return
            }

            if isFaceUp && self.wasFaceDown {
                withAnimation {
                    self.isTranslationSpoilerOn.toggle()
                }

                self.wasFaceDown = false

                HapticsManager.shared.triggerNotificationFeedback(type: .warning)
            }
        }
    }

    private func stopFlipDetection() {
        if self.motionManager.isDeviceMotionActive {
            self.motionManager.stopDeviceMotionUpdates()
        }
    }

    private func deleteItems(offsets: IndexSet) {
        do {
            try self.database.write { db in
                try Word.where { $0.id.in(offsets.map { self.words[$0].id }) }.delete().execute(db)
            }
        } catch {
            self.error = error
        }
    }

}
