import FactoryKit
import Foundation
import LearningKit
import Observation
import WordModelKit

@MainActor
@Observable
final class OnboardingModel {

    enum Phase: Equatable {
        case welcome
        case pick([StarterWord])
        case practice(Word)
        /// When the word comes back if it's remembered every time; the last date is the review that makes it mastered.
        case schedule([Date])

        var step: Int {
            switch self {
            case .welcome:
                0
            case .pick:
                1
            case .practice:
                2
            case .schedule:
                3
            }
        }
    }

    private(set) var phase = Phase.welcome

    var error: any Error?

    @ObservationIgnored @Injected(\Container.vocabulary) private var vocabulary

    private let scheduler = Scheduler()

    /// Leaves the welcome: on to the starter words the person doesn't have yet, or straight to the schedule when there are none.
    func start(settings: AppSettings, savedTerms: Set<String>) {
        let starters = StarterWords.words(learned: settings.selectedLanguage, translation: settings.translationLanguage)
            .filter { !savedTerms.contains($0.term) }
        if starters.isEmpty {
            self.showSchedule(after: nil)
        } else {
            self.phase = .pick(starters)
        }
    }

    func pick(_ starter: StarterWord, settings: AppSettings) {
        do {
            let word = try self.vocabulary.add(
                term: starter.term,
                translation: starter.translation,
                sourceLanguage: settings.selectedLanguage,
                targetLanguage: settings.translationLanguage,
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

}
