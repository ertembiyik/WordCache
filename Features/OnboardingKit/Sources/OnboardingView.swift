import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

/// The introduction: what the app does, a first word to pick, one real review, and when that word comes back.
public struct OnboardingView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @FetchAll private var words: [Word]

    @FetchAll private var savedPacks: [WordPack]

    @State private var pendingImport: [StarterPack]?

    @State private var model = OnboardingModel()

    public init() { }

    public var body: some View {
        VStack(spacing: 0) {
            Button(OnboardingKitStrings.Onboarding.skip) {
                self.model.finish()
            }
            .font(.body.weight(.medium))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
            .padding(.horizontal, 24)
            .readableWidth()

            self.page
                .id(self.model.phase.step)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity),
                ))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.systemBackground)
        .animation(.smooth(duration: 0.35), value: self.model.phase.step)
        .task {
            self.model.loadLanguages()
        }
        .disabled(self.pendingImport != nil)
        .task(id: self.pendingImport) {
            guard let packs = self.pendingImport else {
                return
            }
            await self.model.pickPacks(packs)
            self.pendingImport = nil
        }
        .errorAlert(self.$model.error)
    }

    @ViewBuilder
    private var page: some View {
        switch self.model.phase {
        case .welcome:
            WelcomePage {
                guard let settings = self.settings else {
                    return
                }

                Task {
                    await self.model.start(settings: settings)
                }
            }

        case .speak(let languages, let preselected):
            LanguagePage(
                title: OnboardingKitStrings.Onboarding.Speak.title,
                subtitle: OnboardingKitStrings.Onboarding.Speak.subtitle,
                languages: languages,
                preselected: preselected,
            ) { language in
                guard let settings = self.settings else {
                    return
                }

                Task {
                    await self.model.speak(language, settings: settings)
                }
            }

        case .learn(let languages, let preselected):
            LanguagePage(
                title: OnboardingKitStrings.Onboarding.Learn.title,
                subtitle: OnboardingKitStrings.Onboarding.Learn.subtitle,
                languages: languages,
                preselected: preselected,
            ) { language in
                let words = self.words.filter { StarterPack.sameLanguage($0.sourceLanguage, language) }
                self.model.learn(language, savedTerms: Set(words.map(\.term)), savedPacks: self.savedPacks)
            }

        case .packs(let packs, let fallback):
            PickPackPage(
                packs: packs,
                canPickWord: !fallback.isEmpty,
                onWord: self.model.pickWordInstead,
                onPick: { self.pendingImport = $0 },
            )

        case .pick(let starters):
            PickPage(starters: starters) { starter in
                Haptics.selection()
                self.model.pick(starter)
            }

        case .practice(let word):
            PracticePage(word: word) { grade in
                Task {
                    await self.model.answer(word, grade)
                }
            }

        case .schedule(let dates):
            SchedulePage(dates: dates) {
                guard let settings = self.settings else {
                    return
                }

                self.model.askAboutReminders(settings: settings)
            }

        case .remind(let minute):
            RemindPage(minute: minute) { minute in
                Haptics.success()
                Task {
                    await self.model.remind(at: minute)
                }
            }
        }
    }

}
