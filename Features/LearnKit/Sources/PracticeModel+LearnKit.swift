import ComponentKit
import ExamplesKit
import FactoryKit
import Foundation
import LearningKit
import RemindersKit
import WordModelKit

extension PracticeModel {

    static func app(packID: UUID? = nil) -> PracticeModel {
        let reminders = Container.shared.reminders()
        return PracticeModel(packID: packID) {
            await reminders.reschedule()
        }
    }

    func prioritizeExamples() {
        guard case .session(let session) = self.phase else {
            return
        }
        let upcoming = session.words.dropFirst(session.answered).prefix(3)
        Container.shared.exampleQueue().prioritize(upcoming.filter { session.examples[$0.id] == nil }.map(\.id))
    }

}

extension PracticeModel.Session {

    func flashcardExample(for word: Word) -> FlashcardExample? {
        guard let example = self.examples[word.id], let sentence = example.sentence else {
            return nil
        }
        let code = word.sourceLanguage.languageCode?.identifier ?? ""
        return FlashcardExample(
            text: WordMatcher(language: code, term: word.term).highlighted(in: sentence),
            translation: example.translation,
        )
    }

}

extension PracticeModel.Summary {

    var message: String {
        typealias Message = LearnKitStrings.Learn.Message
        let options: [String] =
            switch self.tier {
            case .perfect:
                [Message.perfect1, Message.perfect2, Message.perfect3]
            case .good:
                [Message.good1, Message.good2, Message.good3]
            case .okay:
                [Message.okay1, Message.okay2, Message.okay3]
            case .low:
                [Message.low1, Message.low2, Message.low3]
            }
        return self.pickMessage(from: options)
    }

}
