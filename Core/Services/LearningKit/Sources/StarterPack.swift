public import Foundation
import OSLog
public import WordModelKit

public struct StarterPack: Identifiable, Hashable, Sendable {
    public enum Topic: String, CaseIterable, Decodable, Sendable {
        case chat
        case entertainment
        case travel
        case food
        case work
        case relationships
        case shopping
    }

    public enum Level: String, CaseIterable, Decodable, Sendable {
        case starter
        case intermediate
        case advanced
    }

    public let artwork: String?
    public let topic: Topic
    public let level: Level
    public let id: String
    public let document: WordPackDocument

    private struct Library: Decodable {
        struct Entry: Decodable {
            let key: String
            let topic: Topic
            let artwork: String?
            let icon: WordPack.Icon?
            let title: String?
            let localizedTitles: [String: String]?
            let level: Level?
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

    private static let byKey = Dictionary(Self.library.packs.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
    private static let interfaceLanguage = Bundle.module.preferredLocalizations.first ?? "en"

    public static func topic(for key: String) -> Topic? {
        Self.byKey[key]?.topic
    }

    public static func matches(_ pack: WordPack, key: String, learn: String, speak: String) -> Bool {
        guard pack.starterKey == key else {
            return false
        }
        guard let entry = Self.byKey[key] else {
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

    public static func metadata(for key: String) -> (title: String, level: Level)? {
        switch key {
        case "everyday": (LearningKitStrings.Starter.everyday, .starter)
        case "food": (LearningKitStrings.Starter.food, .starter)
        case "travel": (LearningKitStrings.Starter.travel, .starter)
        case "home": (LearningKitStrings.Starter.home, .starter)
        case "work": (LearningKitStrings.Starter.work, .starter)
        case "feelings": (LearningKitStrings.Starter.feelings, .starter)
        case "plans": (LearningKitStrings.Starter.plans, .intermediate)
        case "reactions": (LearningKitStrings.Starter.reactions, .intermediate)
        case "nuance": (LearningKitStrings.Starter.nuance, .advanced)
        case "idioms": (LearningKitStrings.Starter.idioms, .advanced)
        case "cafe": (LearningKitStrings.Starter.cafe, .intermediate)
        case "concert": (LearningKitStrings.Starter.concert, .intermediate)
        case "lost": (LearningKitStrings.Starter.lost, .intermediate)
        case "friends": (LearningKitStrings.Starter.friends, .intermediate)
        case "cooking": (LearningKitStrings.Starter.cooking, .intermediate)
        case "film": (LearningKitStrings.Starter.film, .intermediate)
        case "messages": (LearningKitStrings.Starter.messages, .intermediate)
        case "market": (LearningKitStrings.Starter.market, .intermediate)
        case "outdoors": (LearningKitStrings.Starter.outdoors, .intermediate)
        case "stories": (LearningKitStrings.Starter.stories, .advanced)
        case "boundaries": (LearningKitStrings.Starter.boundaries, .advanced)
        case "pitch": (LearningKitStrings.Starter.pitch, .advanced)
        case "support": (LearningKitStrings.Starter.support, .advanced)
        case "humor": (LearningKitStrings.Starter.humor, .advanced)
        case "secondhand": (LearningKitStrings.Starter.secondhand, .intermediate)
        default:
            if let entry = Self.byKey[key], let title = entry.title, let level = entry.level {
                (entry.localizedTitles?[Self.interfaceLanguage] ?? title, level)
            } else {
                nil
            }
        }
    }

    private struct Catalog {
        let learn: Locale.Language
        let speak: Locale.Language
        let packs: [StarterPack]
    }

    /// The last pair's packs: the Packs tab asks on every redraw, and the bundled library never changes.
    private static let catalog = OSAllocatedUnfairLock<Catalog?>(initialState: nil)

    public static func discover(learn: Locale.Language, speak: Locale.Language) -> [Self] {
        guard !Self.sameLanguage(learn, speak) else {
            return []
        }
        if let known = Self.catalog.withLock({ $0 }), known.learn == learn, known.speak == speak {
            return known.packs
        }
        let packs = Self.packs(learn: learn, speak: speak)
        Self.catalog.withLock { $0 = Catalog(learn: learn, speak: speak, packs: packs) }
        return packs
    }

    private static func packs(learn: Locale.Language, speak: Locale.Language) -> [Self] {
        Self.library.packs.compactMap { entry in
            guard let (title, level) = Self.metadata(for: entry.key),
                  let words = entry.words[entry.languageKey(learn)],
                  let translations = entry.words[entry.languageKey(speak)],
                  words.count == translations.count else {
                return nil
            }
            do {
                let cards = zip(words, translations).map { WordPackDocument.Card(word: $0, translation: $1) }
                return Self(
                    artwork: entry.artwork,
                    topic: entry.topic,
                    level: level,
                    id: entry.key,
                    document: try WordPackDocument(
                        title: title,
                        icon: entry.icon,
                        learn: learn.id,
                        speak: speak.id,
                        cards: cards,
                    ),
                )
            } catch {
                Logger(subsystem: "com.ertembiyik.WordCache", category: "Packs")
                    .notice("Invalid starter pack: \(entry.key, privacy: .public)")
                return nil
            }
        }
    }
}
