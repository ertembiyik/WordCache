#if DEBUG
import FactoryKit
import Foundation
import LearningKit
import OSLog
import WordModelKit

/// `-seedSampleWords`: fills an empty database with German words at every stage, for screenshots and trying things out.
enum SampleWords {

    static func seedIfRequested() async {
        guard ProcessInfo.processInfo.arguments.contains("-seedSampleWords") else {
            return
        }

        let vocabulary = Container.shared.vocabulary()
        do {
            guard try await vocabulary.stats().wordCount == 0 else {
                return
            }

            try vocabulary.updateSettings {
                $0.selectedLanguage = Locale.Language(identifier: "de")
                $0.translationLanguage = Locale.Language(identifier: "en")
                $0.hasSeenOnboarding = true
            }
            let german = Locale.Language(identifier: "de")
            let english = Locale.Language(identifier: "en")
            let now = Date()
            let pairs = [
                ("der Hund", "the dog", 6),
                ("die Katze", "the cat", 5),
                ("das Fenster", "the window", 2),
                ("die Brücke", "the bridge", 1),
                ("vergessen", "to forget", 0),
                ("gemütlich", "cosy", 0),
                ("die Sehnsucht", "longing", 0),
                ("der Regenschirm", "the umbrella", 0),
            ]
            for (index, (term, translation, reviews)) in pairs.enumerated() {
                let created = now.addingTimeInterval(-Double(pairs.count - index) * 86_400 * 7)
                var word = try vocabulary.add(
                    term: term,
                    translation: translation,
                    sourceLanguage: german,
                    targetLanguage: english,
                    at: created,
                )
                var reviewedAt = created
                for _ in 0..<reviews {
                    word = try await vocabulary.grade(word, .remembered, at: reviewedAt)
                    reviewedAt = min(word.memory.dueAt, now)
                }
            }
        } catch {
            Logger(subsystem: "com.ertembiyik.WordCache", category: "app")
                .error("Couldn't seed sample words: \(error, privacy: .public)")
        }
    }

}
#endif
