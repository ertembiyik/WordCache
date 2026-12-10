import FactoryKit
import Foundation
import LearningKit
import Observation
import WordModelKit

/// One practice round on the wrist over today's plan: a card at a time, then a summary. The database stays the source of truth.
@MainActor
@Observable
final class WatchLearnModel {

    enum Phase {
        case loading
        /// Nothing to practise right now.
        case caughtUp(LearningStats)
        case session(Session)
        case summary(Summary)
    }

    struct Session {
        let words: [Word]
        /// Words shown translation first: about half of those already studied, so recall is practised both ways.
        let reversedIDs: Set<Word.ID>
        var index = 0
        var isRevealed = false
        var score = 0

        init(words: [Word]) {
            self.words = words
            self.reversedIDs = Set(words.filter { $0.memory.state != .new && Bool.random() }.map(\.id))
        }

        var card: Card? {
            guard self.words.indices.contains(self.index) else {
                return nil
            }

            let word = self.words[self.index]
            let isReversed = self.reversedIDs.contains(word.id)
            return Card(
                word: word,
                front: isReversed ? word.translation : word.term,
                back: isReversed ? word.term : word.translation,
            )
        }
    }

    struct Card {
        let word: Word
        let front: String
        let back: String
    }

    struct Summary {
        let score: Int
        let total: Int
        let message: String
    }

    private(set) var phase = Phase.loading

    var error: any Error?

    /// Answers still being saved; the summary waits for them so the next plan counts every review.
    @ObservationIgnored private var savingGrades = [Task<Void, Never>]()

    @ObservationIgnored
    @Injected(\Container.vocabulary) private var vocabulary

    /// Nothing on screen that a fresh plan would take away: no round in progress, no score being read.
    var isIdle: Bool {
        switch self.phase {
        case .loading, .caughtUp:
            true
        case .session, .summary:
            false
        }
    }

    func load() async {
        do {
            try await self.vocabulary.selectLanguageWithWords()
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

    func select(_ language: Locale.Language) {
        do {
            try self.vocabulary.updateSettings { $0.selectedLanguage = language }
        } catch {
            self.error = error
        }
    }

    func flip() {
        guard case .session(var session) = self.phase else {
            return
        }

        session.isRevealed.toggle()
        self.phase = .session(session)
    }

    /// Counts the answer at once and saves it in the background, so the next card never waits for the database.
    func grade(_ grade: Grade) async {
        guard case .session(var session) = self.phase, let card = session.card else {
            return
        }

        if grade == .remembered {
            session.score += 1
        }
        session.index += 1
        session.isRevealed = false
        self.phase = .session(session)

        self.savingGrades.append(Task {
            do {
                try await self.vocabulary.grade(card.word, grade)
            } catch {
                self.error = error
            }
        })

        guard session.card == nil else {
            return
        }

        for task in self.savingGrades {
            await task.value
        }
        self.savingGrades = []
        self.phase = .summary(Summary(
            score: session.score,
            total: session.words.count,
            message: Self.message(score: session.score, total: session.words.count),
        ))
    }

    private static func message(score: Int, total: Int) -> String {
        typealias Message = WatchLearnKitStrings.Learn.Message
        let ratio = Double(score) / Double(max(total, 1))
        let messages: [String] =
            switch ratio {
            case 1:
                [Message.perfect1, Message.perfect2, Message.perfect3]
            case 0.7...:
                [Message.good1, Message.good2, Message.good3]
            case 0.4..<0.7:
                [Message.okay1, Message.okay2, Message.okay3]
            default:
                [Message.low1, Message.low2, Message.low3]
            }
        return messages.randomElement() ?? Message.good1
    }

}
