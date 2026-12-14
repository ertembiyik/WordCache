import FactoryKit
import Foundation
import LearningKit
import Observation
import RemindersKit
import WordModelKit

@MainActor
@Observable
final class OnboardingModel {

    enum Phase: Equatable {
        case welcome
        /// Choosing the language the person speaks, which words are translated into; the wheel opens on `preselected`.
        case speak([Locale.Language], preselected: Locale.Language)
        /// Choosing the language to learn, among those the person doesn't speak.
        case learn([Locale.Language], preselected: Locale.Language)
        case packs([StarterPack], fallback: [StarterWord])
        case pick([StarterWord])
        case practice(Word)
        /// When the word comes back if it's remembered every time; the last date is the review that makes it mastered.
        case schedule([Date])
        /// Choosing when the daily reminder comes; opens on `minute`.
        case remind(minute: Int)

        var step: Int {
            switch self {
            case .welcome:
                0
            case .speak:
                1
            case .learn:
                2
            case .packs, .pick:
                3
            case .practice:
                4
            case .schedule:
                5
            case .remind:
                6
            }
        }
    }

    private(set) var phase = Phase.welcome

    var error: any Error?

    @ObservationIgnored @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored @Injected(\Container.reminders) private var reminders

    private let scheduler = Scheduler()

    /// Started with the welcome, so the wheels get their whole list at once: one that grows later loses its place.
    @ObservationIgnored private var languages: Task<[Locale.Language], Never>?

    @ObservationIgnored private var spoken = Locale.current.language

    @ObservationIgnored private var learned = Locale.current.language

    func loadLanguages() {
        self.languages = self.languages ?? Task {
            await SupportedLanguages.load()
        }
    }

    /// Leaves the welcome for the wheel of spoken languages, opened on the phone's language.
    func start(settings: AppSettings) async {
        self.loadLanguages()
        let languages = await self.languages?.value ?? []
        let preselected = Self.match(Locale.current.language, among: languages)
            ?? Self.match(settings.translationLanguage, among: languages)
            ?? settings.translationLanguage
        self.phase = .speak(Self.including(preselected, in: languages), preselected: preselected)
    }

    /// Saves the spoken language and goes on to the languages left to learn, opened on the one being learned now.
    func speak(_ language: Locale.Language, settings: AppSettings) async {
        // Skipping from the next step must not leave someone learning the language they speak.
        let current = settings.selectedLanguage.languageCode == language.languageCode
            ? AppSettings.learnedLanguage(speaking: language)
            : settings.selectedLanguage
        do {
            try self.vocabulary.updateSettings {
                $0.translationLanguage = language
                $0.selectedLanguage = current
            }
        } catch {
            self.error = error
            return
        }

        self.spoken = language
        let languages = (await self.languages?.value ?? []).filter { $0.languageCode != language.languageCode }
        let preselected = Self.match(current, among: languages) ?? current
        self.phase = .learn(Self.including(preselected, in: languages), preselected: preselected)
    }

    /// Saves the language to learn, then goes on to the starter words the person doesn't have yet, or straight to the
    /// schedule when there are none.
    func learn(_ language: Locale.Language, savedTerms: Set<String>) {
        do {
            try self.vocabulary.updateSettings { $0.selectedLanguage = language }
        } catch {
            self.error = error
            return
        }

        self.learned = language
        let starters = StarterWords.words(learned: language, translation: self.spoken)
            .filter { !savedTerms.contains($0.term) }
        let packs = StarterPack.offered(learn: language, speak: self.spoken)
        if !packs.isEmpty {
            self.phase = .packs(packs, fallback: starters)
        } else if starters.isEmpty {
            self.showSchedule(after: nil)
        } else {
            self.phase = .pick(starters)
        }
    }

    func pickWordInstead() {
        guard case .packs(_, let fallback) = self.phase else {
            return
        }
        self.phase = .pick(fallback)
    }

    func pickPack(_ starter: StarterPack) async {
        do {
            let snapshot = try await self.vocabulary.importPack(starter.document, origin: .starter, starterKey: starter.id)
            guard let word = snapshot.words.first else {
                throw WordPackDocument.Failure.unavailable
            }
            self.phase = .practice(word)
        } catch {
            self.error = error
        }
    }

    func pick(_ starter: StarterWord) {
        do {
            let word = try self.vocabulary.add(
                term: starter.term,
                translation: starter.translation,
                sourceLanguage: self.learned,
                targetLanguage: self.spoken,
            )
            self.phase = .practice(word)
        } catch {
            self.error = error
        }
    }

    func answer(_ word: Word, _ grade: Grade) async {
        do {
            self.showSchedule(after: try await self.vocabulary.grade(word, grade))
        } catch {
            self.error = error
        }
    }

    func askAboutReminders(settings: AppSettings) {
        // A reminder that is on keeps its time; otherwise the evening is suggested.
        self.phase = .remind(minute: settings.remindersEnabled ? settings.reminderMinute : ReminderTime.evening)
    }

    /// Turns the daily reminder on at `minute` when notifications are allowed (asking first), or off for nil, and ends
    /// the introduction either way.
    func remind(at minute: Int?) async {
        let isAllowed =
            if minute != nil {
                await self.reminders.requestPermission() == .allowed
            } else {
                false
            }
        do {
            try self.vocabulary.updateSettings {
                $0.remindersEnabled = isAllowed
                if let minute, isAllowed {
                    $0.reminderMinute = minute
                }
            }
            await self.reminders.reschedule()
        } catch {
            self.error = error
        }
        self.finish()
    }

    func finish() {
        do {
            try self.vocabulary.updateSettings { $0.hasSeenOnboarding = true }
        } catch {
            self.error = error
        }
    }

    /// The schedule of the word just answered, or of any new word when none was picked.
    private func showSchedule(after word: Word?) {
        do {
            if let word {
                let next = word.memory.dueAt
                self.phase = .schedule([next] + (try self.scheduler.pathToMastered(for: word, from: next)))
            } else {
                let english = Locale.Language(identifier: "en")
                let example = Word(term: "", translation: "", sourceLanguage: english, targetLanguage: english)
                self.phase = .schedule(try self.scheduler.pathToMastered(for: example, from: Date()))
            }
        } catch {
            self.error = error
        }
    }

    /// The listed language that is `language`: the same one, else its regional variant, else any of its variants.
    private static func match(_ language: Locale.Language, among languages: [Locale.Language]) -> Locale.Language? {
        let variants = languages.filter { $0.languageCode == language.languageCode }
        return variants.first { $0.id == language.id }
            ?? variants.first { $0.maximalIdentifier == language.maximalIdentifier }
            ?? variants.first
    }

    private static func including(_ language: Locale.Language, in languages: [Locale.Language]) -> [Locale.Language] {
        languages.contains { $0.id == language.id } ? languages : [language] + languages
    }

}
