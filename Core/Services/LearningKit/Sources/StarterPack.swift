public import Foundation
import OSLog
public import WordModelKit

public struct StarterPack: Identifiable, Hashable, Sendable {
    public enum Level: Sendable {
        case starter
        case intermediate
        case advanced
    }

    public let level: Level
    public let id: String
    public let document: WordPackDocument

    private struct Library: Decodable {
        struct Entry: Decodable {
            let key: String
            let words: [String: [String]]

            func languageKey(_ language: Locale.Language) -> String {
                if self.words[language.id] != nil {
                    return language.id
                }
                if let code = language.languageCode?.identifier,
                   let script = language.script?.identifier,
                   self.words["\(code)-\(script)"] != nil {
                    return "\(code)-\(script)"
                }
                return language.languageCode?.identifier ?? language.id
            }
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

    public static func matches(_ pack: WordPack, key: String, learn: String, speak: String) -> Bool {
        guard pack.starterKey == key else {
            return false
        }
        guard let entry = Self.library.packs.first(where: { $0.key == key }) else {
            return pack.learn == learn && pack.speak == speak
        }
        return entry.languageKey(.init(identifier: pack.learn)) == entry.languageKey(.init(identifier: learn))
            && entry.languageKey(.init(identifier: pack.speak)) == entry.languageKey(.init(identifier: speak))
    }

    public static func sameLanguage(_ first: Locale.Language, _ second: Locale.Language) -> Bool {
        first.languageCode == second.languageCode && first.script == second.script
    }

    public static func offered(learn: Locale.Language, speak: Locale.Language) -> [Self] {
        Self.discover(learn: learn, speak: speak).filter { $0.level == .starter }
    }

    public static func discover(learn: Locale.Language, speak: Locale.Language) -> [Self] {
        guard !Self.sameLanguage(learn, speak) else {
            return []
        }
        return Self.library.packs.compactMap { entry in
            let title: String
            var level = Level.starter
            switch entry.key {
            case "everyday": title = LearningKitStrings.Starter.everyday

            case "food": title = LearningKitStrings.Starter.food

            case "travel": title = LearningKitStrings.Starter.travel

            case "home": title = LearningKitStrings.Starter.home

            case "work": title = LearningKitStrings.Starter.work

            case "feelings": title = LearningKitStrings.Starter.feelings

            case "plans":
                level = .intermediate
                title = LearningKitStrings.Starter.plans

            case "reactions":
                level = .intermediate
                title = LearningKitStrings.Starter.reactions

            case "nuance":
                level = .advanced
                title = LearningKitStrings.Starter.nuance

            case "idioms":
                level = .advanced
                title = LearningKitStrings.Starter.idioms

            case "cafe":
                level = .intermediate
                title = LearningKitStrings.Starter.cafe

            case "concert":
                level = .intermediate
                title = LearningKitStrings.Starter.concert

            case "lost":
                level = .intermediate
                title = LearningKitStrings.Starter.lost

            case "friends":
                level = .intermediate
                title = LearningKitStrings.Starter.friends

            case "cooking":
                level = .intermediate
                title = LearningKitStrings.Starter.cooking

            case "film":
                level = .intermediate
                title = LearningKitStrings.Starter.film

            case "messages":
                level = .intermediate
                title = LearningKitStrings.Starter.messages

            case "market":
                level = .intermediate
                title = LearningKitStrings.Starter.market

            case "outdoors":
                level = .intermediate
                title = LearningKitStrings.Starter.outdoors

            case "stories":
                level = .advanced
                title = LearningKitStrings.Starter.stories

            case "boundaries":
                level = .advanced
                title = LearningKitStrings.Starter.boundaries

            case "pitch":
                level = .advanced
                title = LearningKitStrings.Starter.pitch

            case "support":
                level = .advanced
                title = LearningKitStrings.Starter.support

            case "humor":
                level = .advanced
                title = LearningKitStrings.Starter.humor

            case "secondhand":
                level = .intermediate
                title = LearningKitStrings.Starter.secondhand

            default: return nil
            }
            guard let words = entry.words[entry.languageKey(learn)],
                  let translations = entry.words[entry.languageKey(speak)],
                  words.count == translations.count else {
                return nil
            }
            do {
                let cards = zip(words, translations).map { WordPackDocument.Card(word: $0, translation: $1) }
                return Self(
                    level: level,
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
