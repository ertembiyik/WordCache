import SwiftUI
import NavigatorUI
import SQLiteData
import CoreMotion
import Translation
import Dependencies

struct WordsListScreenView: View {

    @State private var selectedLanguage = Locale.Language(identifier: Locale.LanguageCode.english.identifier)

    @State private var defaultTranslationLanguage = Locale.Language(identifier: Locale.LanguageCode.russian.identifier)

    @FetchAll
    private var words: [Word]

    @FetchOne(AppSettings.find(AppSettings.primaryKey))
    private var appSettings: AppSettings?

    @State private var isTranslationSpoilerOn = true

    @State private var wasFaceDown = false

    @State private var motionManager = CMMotionManager()

    @State private var supportedLanguages: [Locale.Language] = []

    @State private var error: Error?

    @Dependency(\.defaultDatabase) private var database

    private let languageAvailability = LanguageAvailability()

    var body: some View {
        ManagedNavigationStack { navigator in
            List(self.words) { word in
                WordListCellView(word: word, isTranslationSpoilerOn: self.isTranslationSpoilerOn)
            }
            .navigationDestinationAutoReceive(WordsListScreenViewDestinations.self)
            .safeAreaInset(edge: .bottom) {
                ActionButton(title: "Add new Word") {
                    HapticsManager.shared.triggerSelectionFeedback()

                    navigator.navigate(to: WordsListScreenViewDestinations.new(
                        source: self.selectedLanguage,
                        target: self.defaultTranslationLanguage,
                        supportedLanguages: self.supportedLanguages)
                    )
                }
                .disabled(self.supportedLanguages.isEmpty)
                .padding(.horizontal, 20)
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
                                    try self.persistAppSettings(selected: language, translation: self.defaultTranslationLanguage)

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
            .onAppear {
                self.startFlipDetection()
            }
            .onDisappear {
                self.stopFlipDetection()
            }
            .errorAlert(error: self.$error)
            .task(id: self.defaultTranslationLanguage) {
                self.supportedLanguages = await self.languageAvailability.supportedLanguages.sorted(by: { lhs, rhs in
                    lhs.fullDisplayName < rhs.fullDisplayName
                }).filter { $0.id != self.defaultTranslationLanguage.id }
            }
            .onChange(of: self.appSettings) {
                guard let appSettings else {
                    return
                }

                self.selectedLanguage = appSettings.selectedLanguage
                self.defaultTranslationLanguage = appSettings.defaultTranslationLanguage
            }
            .task(id: self.selectedLanguage) {
                do {
                    try await self.$words.load(
                        Word
                            .where(\.isLearning)
                            .and(Word.where { $0.sourceLanguage.eq(self.selectedLanguage) })
                            .order { $0.createdAt.desc() }
                    )
                } catch {
                    self.error = error
                }
            }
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

}
