public import Foundation
import OSLog
public import WordModelKit

public struct StarterPack: Identifiable, Hashable, Sendable {
    public let id: String
    public let document: WordPackDocument

    private struct Library: Decodable {
        struct Entry: Decodable {
            let key: String
            let words: [String: [String]]
        }

        let packs: [Entry]
    }

    private static let library: Library = {
        do {
            guard let url = Bundle.module.resourceURL?.appendingPathComponent("StarterPacks.json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode(Library.self, from: Data(contentsOf: url))
        } catch {
            Logger(subsystem: "com.ertembiyik.WordCache", category: "Packs")
                .error("Starter packs unavailable: \(error, privacy: .public)")
            return Library(packs: [])
        }
    }()

    public static func offered(learn: Locale.Language, speak: Locale.Language) -> [Self] {
        Self.library.packs.compactMap { entry in
            let title: String
            switch entry.key {
            case "everyday": title = LearningKitStrings.Starter.everyday
            case "food": title = LearningKitStrings.Starter.food
            case "travel": title = LearningKitStrings.Starter.travel
            case "home": title = LearningKitStrings.Starter.home
            case "work": title = LearningKitStrings.Starter.work
            case "feelings": title = LearningKitStrings.Starter.feelings
            default: return nil
            }
            guard let words = entry.words[learn.id] ?? entry.words[learn.languageCode?.identifier ?? ""],
                  let translations = entry.words[speak.id] ?? entry.words[speak.languageCode?.identifier ?? ""],
                  words.count == translations.count else {
                return nil
            }
            do {
                let cards = zip(words, translations).map { WordPackDocument.Card(word: $0, translation: $1) }
                return Self(
                    id: entry.key,
                    document: try WordPackDocument(title: title, learn: learn.id, speak: speak.id, cards: cards),
                )
            } catch {
                Logger(subsystem: "com.ertembiyik.WordCache", category: "Packs")
                    .notice("Invalid starter pack: \(entry.key, privacy: .public)")
                return nil
            }
        }
    }
}
