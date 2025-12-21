import SwiftUI
import NavigatorUI
import SQLiteData
import CoreMotion

struct WordsListScreenView: View {

    @State private var selectedLanguage: WordLanguage = .english

    @FetchAll(Word.where(\.isLearning).order(by: \.createdAt))
    private var words: [Word]

    @State private var isTranslationSpoilerOn = true

    @State private var wasFaceDown = false

    @State private var motionManager = CMMotionManager()

    var body: some View {
        ManagedNavigationStack { navigator in
            List(self.words) { word in
                WordListCellView(word: word, isTranslationSpoilerOn: self.isTranslationSpoilerOn)
            }
            .navigationDestinationAutoReceive(WordsListScreenViewDestinations.self)
            .safeAreaInset(edge: .bottom) {
                ActionButton(title: "Add new Word") {
                    HapticsManager.shared.triggerSelectionFeedback()

                    navigator.navigate(to: WordsListScreenViewDestinations.new(source: self.selectedLanguage, target: .russian))
                }
                .padding(.horizontal, 20)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(WordLanguage.allCases) { language in
                            Button {
                                self.selectedLanguage = language
                            } label: {
                                HStack {
                                    Text(language.displayName)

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
            .navigationTitle(self.selectedLanguage.displayName)
            .toolbarTitleDisplayMode(.inlineLarge)
            .onAppear {
                self.startFlipDetection()
            }
            .onDisappear {
                self.stopFlipDetection()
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

}
