import ComponentKit
import FactoryKit
import Foundation
import LearningKit
import Observation
import RemindersKit
import SpeechKit
import WordModelKit

/// One practice round over today's plan: grade each card, then a summary; the database stays the source of truth.
@MainActor
@Observable
final class LearnModel {

    enum Phase {
        case loading
        /// Nothing to practise right now.
        case caughtUp(LearningStats)
        case session(Session)
        case summary(Summary)
    }

    struct Session {
        /// Identifies the round, so restarting with the same words still resets the card stack.
        let id = UUID()
        let words: [Word]
        var remembered = [Word]()
        var forgotten = [Word]()

        var answered: Int {
            self.remembered.count + self.forgotten.count
        }
    }

    struct Summary {
        let remembered: [Word]
        let forgotten: [Word]
        let stats: LearningStats
        /// Ask once, after the first finished round, rather than at launch.
        let offersReminders: Bool
    }

    private(set) var phase = Phase.loading

    var error: any Error?

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    @ObservationIgnored
    @Injected(\Container.reminders) private var reminders

    @ObservationIgnored
    @Injected(\Container.pronouncer) private var pronouncer

    func load() async {
        do {
            let plan = try await self.vocabulary.sessionPlan()
            if plan.isEmpty {
                self.phase = .caughtUp(try await self.vocabulary.stats())
            } else {
                self.phase = .session(Session(words: plan.words))
            }
        } catch {
            self.error = error
        }
    }

    func grade(_ word: Word, _ grade: Grade) {
        guard case .session(var session) = self.phase else {
            return
        }

        do {
            try self.vocabulary.grade(word, grade)
        } catch {
            self.error = error
            return
        }

        switch grade {
        case .remembered:
            session.remembered.append(word)
        case .forgot:
            session.forgotten.append(word)
        }
        self.phase = .session(session)
    }

    func finish() async {
        guard case .session(let session) = self.phase else {
            return
        }

        do {
            let stats = try await self.vocabulary.stats()
            let settings = try await self.vocabulary.settings()
            let offersReminders = !settings.remindersEnabled ? await self.reminders.permission() == .notAsked : false
            self.phase = .summary(Summary(
                remembered: session.remembered,
                forgotten: session.forgotten,
                stats: stats,
                offersReminders: offersReminders,
            ))
            Haptics.success()
        } catch {
            self.error = error
        }
        await self.reminders.reschedule()
    }

    /// Practises the words just forgotten once more; FSRS treats it as an early review.
    func reviewForgottenAgain() async {
        guard case .summary(let summary) = self.phase, !summary.forgotten.isEmpty else {
            await self.load()
            return
        }

        do {
            let ids = Set(summary.forgotten.map(\.id))
            let words = try await self.vocabulary.words(ids: ids)
            self.phase = .session(Session(words: words))
        } catch {
            self.error = error
        }
    }

    func turnOnReminders() async {
        guard await self.reminders.requestPermission() == .allowed else {
            self.dismissReminderOffer()
            return
        }

        do {
            try self.vocabulary.updateSettings { $0.remindersEnabled = true }
        } catch {
            self.error = error
        }
        await self.reminders.reschedule()
        self.dismissReminderOffer()
    }

    func dismissReminderOffer() {
        guard case .summary(let summary) = self.phase else {
            return
        }

        self.phase = .summary(Summary(
            remembered: summary.remembered,
            forgotten: summary.forgotten,
            stats: summary.stats,
            offersReminders: false,
        ))
    }

    func pronounce(_ word: Word, isAutomatic: Bool) {
        self.pronouncer.speak(word.term, language: word.sourceLanguage, isAutomatic: isAutomatic)
    }

}
