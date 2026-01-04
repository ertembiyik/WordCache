import SwiftUI
import NavigatorUI
import SQLiteData
import CoreMotion
import Translation
import Dependencies
import SwiftUIIntrospect

struct WordsListScreenView: View {

    @Binding var selectedLanguage: Locale.Language

    @Binding var defaultTranslationLanguage: Locale.Language

    let supportedLanguages: [Locale.Language]

    @State @FetchAll var words: [Word] = []

    @State private var isTranslationSpoilerOn = true

    @State private var wasFaceDown = false

    @State private var motionManager = CMMotionManager()

    @State private var error: Error?

    @Dependency(\.defaultDatabase) private var database

    var body: some View {
        ManagedNavigationStack { navigator in
            List {
                ForEach(self.words) { word in
                    WordListCellView(word: word, isTranslationSpoilerOn: self.isTranslationSpoilerOn)
                }
                .onDelete { indexSet in
                    self.deleteItems(offsets: indexSet)
                }
            }
            .overlay {
                ContentUnavailableView("No words yet",
                                       systemImage: "doc.append",
                                       description: Text("Try adding a word by tapping a button below"))
                    .opacity(self.words.isEmpty ? 1 : 0)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(self.supportedLanguages) { language in
                            Button {
                                do {
                                    try self.persistAppSettings(selected: language,
                                                                translation: self.defaultTranslationLanguage)

                                    self.selectedLanguage = language
                                } catch {
                                    self.error = error
                                }
                            } label: {
                                HStack {
                                    Text("\(language.fullDisplayName) \(LanguageFlags.all[language.id] ?? "🏳️")")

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
            .navigationTitle("\(self.selectedLanguage.displayName) \(LanguageFlags.all[self.selectedLanguage.id] ?? "🏳️")")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task(id: self.selectedLanguage.id) {
                do {
                    try await self.$words.wrappedValue.load(
                        Word
                            .where(\.isLearning)
                            .and(Word.where { $0.sourceLanguage.eq(self.selectedLanguage) })
                            .order { $0.createdAt.desc() }
                    )
                } catch {
                    self.error = error
                }
            }
            .onAppear {
                self.startFlipDetection()
            }
            .onDisappear {
                self.stopFlipDetection()
            }
            .errorAlert(error: self.$error)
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

    private func persistAppSettings(selected: Locale.Language, translation: Locale.Language) throws {
        try self.database.write { db in
            try AppSettings.upsert {
                AppSettings(selectedLanguageIdentifier: selected.id,
                            defaultTranslationLanguageIdentifier: translation.id)
            }
            .execute(db)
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
