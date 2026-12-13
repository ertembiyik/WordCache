import CustomDump
import Dependencies
import DependenciesTestSupport
import Foundation
import LearningKit
import MCP
import SQLiteData
import Testing
import WordModelKit
@testable import MCPServerKit

@Suite(.timeLimit(.minutes(1)), .dependencies { try $0.bootstrapDatabase() })
struct WordToolsTests {

    private struct NoTranslation: Error { }

    @Dependency(\.defaultDatabase) private var database

    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private var vocabulary: Vocabulary {
        Vocabulary(database: self.database)
    }

    /// Tools over the test database, learning German from English, with a translator that knows one word.
    private func tools(now: Date? = nil) throws -> WordTools {
        try self.vocabulary.updateSettings {
            $0.selectedLanguage = Locale.Language(identifier: "de")
            $0.translationLanguage = Locale.Language(identifier: "en")
        }
        let now = now ?? self.start
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return WordTools(
            vocabulary: self.vocabulary,
            database: self.database,
            translate: { text, _, _ in
                guard text == "der Hund" else {
                    throw NoTranslation()
                }

                return "the dog"
            },
            translationLanguages: { _ in
                [
                    WordTools.OnDeviceLanguage(language: Locale.Language(identifier: "de"), isInstalled: true),
                    WordTools.OnDeviceLanguage(language: Locale.Language(identifier: "ja"), isInstalled: false),
                ]
            },
            now: { now },
            calendar: calendar,
        )
    }

    @Test
    func `Languages are those with words and those the Mac translates, each with its count and translation state`() async throws {
        let tools = try self.tools()
        _ = try await tools.addWord(.init(term: "die Katze", translation: "the cat"))
        _ = try await tools.addWord(.init(term: "el gato", language: "es", translation: "the cat"))

        let languages = try await tools.listLanguages(.init())
        expectNoDifference(
            languages,
            WordToolOutputs.Languages(
                selectedLanguage: "de",
                translationLanguage: "en",
                languages: [
                    .init(code: "de", name: "German", words: 1, onDeviceTranslation: "installed"),
                    .init(code: "ja", name: "Japanese", words: 0, onDeviceTranslation: "not_installed"),
                    .init(code: "es", name: "Spanish", words: 1, onDeviceTranslation: "unsupported"),
                ],
            ),
        )
    }

    @Test
    func `Every word tool's result has what its output schema requires`() async throws {
        let catalog = WordToolCatalog(tools: try self.tools())
        let word = try await catalog.tools.addWord(.init(term: "die Katze", translation: "the cat"))
        let arguments: [String: [String: Value]] = [
            "wordcache_add_word": ["term": "der Hund"],
            "wordcache_record_review": ["word_id": .string(word.id), "result": "remembered"],
        ]
        for tool in WordToolCatalog.wordDefinitions {
            let result = try await catalog.call(.init(name: tool.name, arguments: arguments[tool.name]))
            expectNoDifference(result.isError ?? false, false, "\(tool.name)")
            let required = try #require(tool.outputSchema?.objectValue?["required"]?.arrayValue).compactMap(\.stringValue)
            let returned = try #require(result.structuredContent?.objectValue).keys
            expectNoDifference(Set(required).subtracting(returned), [], "\(tool.name)")
        }
    }

    @Test
    func `A word is added with the given translation, in the app's languages unless others are named`() async throws {
        let tools = try self.tools()
        let word = try await tools.addWord(.init(term: " die Katze ", translation: "the cat"))
        expectNoDifference(word.term, "die Katze")
        expectNoDifference(word.translation, "the cat")
        expectNoDifference(word.language, "de")
        expectNoDifference(word.translationLanguage, "en")
        expectNoDifference(word.stage, "new")
        expectNoDifference(word.dueAt, nil)

        let spanish = try await tools.addWord(.init(term: "el gato", language: "es", translation: "the cat"))
        expectNoDifference(spanish.language, "es")

        let saved = try await self.database.read { db in
            try Word.order { $0.term }.fetchAll(db)
        }
        expectNoDifference(saved.map(\.term), ["die Katze", "el gato"])
    }

    @Test
    func `A word without a translation is translated on device, or refused with what to do next`() async throws {
        let tools = try self.tools()
        let word = try await tools.addWord(.init(term: "der Hund"))
        expectNoDifference(word.translation, "the dog")

        await #expect(throws: WordToolError.translationUnavailable(from: "de", to: "en")) {
            try await tools.addWord(.init(term: "die Brücke"))
        }
        let count = try await self.database.read { db in
            try Word.fetchCount(db)
        }
        expectNoDifference(count, 1)
    }

    @Test
    func `A word already saved, an empty term and an unknown language are refused`() async throws {
        let tools = try self.tools()
        let word = try await tools.addWord(.init(term: "Über", translation: "over"))

        await #expect(throws: WordToolError.alreadySaved(term: "Über", id: word.id)) {
            try await tools.addWord(.init(term: "über", translation: "about"))
        }
        await #expect(throws: WordToolError.emptyTerm) {
            try await tools.addWord(.init(term: "  ", translation: "nothing"))
        }
        await #expect(throws: WordToolError.unknownLanguage("zz-not-a-language")) {
            try await tools.addWord(.init(term: "word", language: "zz-not-a-language", translation: "word"))
        }
    }

    @Test
    func `Search finds text in the term or the translation, filters by stage, and pages`() async throws {
        let tools = try self.tools()
        for (index, (term, translation)) in [("der Hund", "the dog"), ("die Katze", "the cat"), ("über", "over")].enumerated() {
            try self.vocabulary.add(
                term: term,
                translation: translation,
                sourceLanguage: Locale.Language(identifier: "de"),
                targetLanguage: Locale.Language(identifier: "en"),
                at: self.start.addingTimeInterval(Double(index)),
            )
        }
        try self.vocabulary.add(
            term: "el perro",
            translation: "the dog",
            sourceLanguage: Locale.Language(identifier: "es"),
            targetLanguage: Locale.Language(identifier: "en"),
        )

        let all = try await tools.searchWords(.init())
        expectNoDifference(all.words.map(\.term), ["über", "die Katze", "der Hund"])
        expectNoDifference(all.total, 3)
        expectNoDifference(all.hasMore, false)

        let folded = try await tools.searchWords(.init(query: "UBER"))
        expectNoDifference(folded.words.map(\.term), ["über"])
        let translated = try await tools.searchWords(.init(query: "the"))
        expectNoDifference(translated.words.map(\.term), ["die Katze", "der Hund"])
        let spanish = try await tools.searchWords(.init(query: "dog", language: "es"))
        expectNoDifference(spanish.words.map(\.term), ["el perro"])
        let mastered = try await tools.searchWords(.init(stage: "mastered"))
        expectNoDifference(mastered.total, 0)

        let first = try await tools.searchWords(.init(limit: 2))
        expectNoDifference(first.words.map(\.term), ["über", "die Katze"])
        expectNoDifference(first.hasMore, true)
        expectNoDifference(first.nextOffset, 2)
        let second = try await tools.searchWords(.init(limit: 2, offset: 2))
        expectNoDifference(second.words.map(\.term), ["der Hund"])
        expectNoDifference(second.nextOffset, nil)

        await #expect(throws: WordToolError.invalidArgument(name: "limit", expected: "between 1 and 200")) {
            try await tools.searchWords(.init(limit: 0))
        }
        await #expect(throws: WordToolError.invalidArgument(name: "stage", expected: "\"new\", \"learning\" or \"mastered\"")) {
            try await tools.searchWords(.init(stage: "old"))
        }
    }

    @Test
    func `A review goes through the scheduler: the word is rescheduled and the review is kept`() async throws {
        let tools = try self.tools()
        let word = try await tools.addWord(.init(term: "der Hund"))

        let review = try await tools.recordReview(.init(wordID: word.id, result: "remembered"))
        expectNoDifference(review.word.stage, "learning")
        expectNoDifference(review.word.reviews, 1)
        #expect(review.word.dueAt != nil)

        let reviews = try await self.database.read { db in
            try Review.fetchAll(db)
        }
        expectNoDifference(reviews.map(\.grade), [.remembered])
        expectNoDifference(reviews.map(\.wordID.uuidString), [word.id])

        await #expect(throws: WordToolError.invalidArgument(name: "result", expected: "\"remembered\" or \"forgot\"")) {
            try await tools.recordReview(.init(wordID: word.id, result: "easy"))
        }
        await #expect(throws: WordToolError.invalidWordID("42")) {
            try await tools.recordReview(.init(wordID: "42", result: "forgot"))
        }
        let missing = UUID().uuidString
        await #expect(throws: WordToolError.wordNotFound(missing)) {
            try await tools.recordReview(.init(wordID: missing, result: "forgot"))
        }

        try self.vocabulary.setArchived(true, ids: [try #require(UUID(uuidString: word.id))])
        await #expect(throws: WordToolError.wordArchived(word.id)) {
            try await tools.recordReview(.init(wordID: word.id, result: "forgot"))
        }
    }

    @Test
    func `Due words are the studied ones due by the end of today; new ones are only counted`() async throws {
        let tools = try self.tools()
        let studied = try await tools.addWord(.init(term: "der Hund"))
        _ = try await tools.addWord(.init(term: "die Katze", translation: "the cat"))
        // Forgotten, so it comes back within minutes.
        _ = try await tools.recordReview(.init(wordID: studied.id, result: "forgot"))

        let due = try await tools.listDueWords(.init())
        expectNoDifference(due.language, "de")
        expectNoDifference(due.due.words.map(\.term), ["der Hund"])
        expectNoDifference(due.due.total, 1)
        expectNoDifference(due.newWordsWaiting, 1)
    }

    @Test
    func `Statistics count the period, the stages, what is due and the streak`() async throws {
        let tools = try self.tools()
        let word = try await tools.addWord(.init(term: "der Hund"))
        _ = try await tools.addWord(.init(term: "die Katze", translation: "the cat"))
        _ = try await tools.recordReview(.init(wordID: word.id, result: "forgot"))
        _ = try await tools.recordReview(.init(wordID: word.id, result: "remembered"))

        let statistics = try await tools.statistics(.init())
        expectNoDifference(
            statistics,
            WordToolOutputs.Statistics(
                language: "de",
                period: .init(name: "week", added: 2, reviews: 2, mastered: 0),
                stages: .init(new: 1, learning: 1, mastered: 0),
                archived: 0,
                dueNow: 0,
                reviewsAllTime: 2,
                rememberedRate: 0.5,
                streakDays: 1,
            ),
        )

        await #expect(throws: WordToolError.invalidArgument(name: "period", expected: "\"week\", \"month\" or \"year\"")) {
            try await tools.statistics(.init(period: "decade"))
        }
    }

    @Test
    func `A call names its tool and arguments in JSON; what goes wrong comes back as an error the model can read`() async throws {
        let catalog = WordToolCatalog(tools: try self.tools())

        let added = try await catalog.call(.init(name: "wordcache_add_word", arguments: ["term": "der Hund"]))
        #expect(added.isError != true)
        expectNoDifference(added.structuredContent?.objectValue?["translation"], "the dog")

        let duplicate = try await catalog.call(.init(name: "wordcache_add_word", arguments: ["term": "der Hund"]))
        expectNoDifference(duplicate.isError, true)

        let missing = try await catalog.call(.init(name: "wordcache_record_review", arguments: ["result": "forgot"]))
        expectNoDifference(missing.isError, true)
        expectNoDifference(
            missing.content,
            [.text(text: "Invalid arguments for wordcache_record_review: `word_id` is required.", annotations: nil, _meta: nil)],
        )

        await #expect(throws: MCPError.self) {
            try await catalog.call(.init(name: "wordcache_delete_word", arguments: [:]))
        }
    }

    @Test
    func `Every word tool is prefixed, described and hinted; only adding and reviewing write, and nothing destroys`() {
        let tools = WordToolCatalog.wordDefinitions
        expectNoDifference(
            tools.map(\.name),
            [
                "wordcache_add_word",
                "wordcache_search_words",
                "wordcache_list_due_words",
                "wordcache_record_review",
                "wordcache_get_statistics",
                "wordcache_list_languages",
            ],
        )
        expectNoDifference(tools.map(\.annotations.readOnlyHint), [false, true, true, false, true, true])
        expectNoDifference(tools.map(\.annotations.destructiveHint), [false, false, false, false, false, false])
        #expect(tools.allSatisfy { $0.description?.isEmpty == false })
    }

    @Test
    func `pack tools`() async throws {
        let client = PackClient { request in
            if request.httpMethod == "DELETE" {
                return (Data(), 204)
            }
            return (Data(#"{"id":"01234abcDE","url":"https://wordcache.app/p/01234abcDE","deleteToken":"secret"}"#.utf8), 201)
        }
        let catalog = WordToolCatalog(tools: try self.tools(), confirm: { _ in true }, client: client)
        let declined = WordToolCatalog(tools: catalog.tools)
        let card: Value = ["word": "Ei", "translation": "egg"]
        let document: Value = ["wordcache": 1, "title": "Food", "color": "mint", "learn": "de", "speak": "en", "cards": [card]]
        var id = Value.null
        for name in [
            "create_pack",
            "list_packs",
            "read_pack",
            "update_pack",
            "add_cards",
            "edit_card",
            "remove_cards",
            "share_pack",
            "delete_pack",
        ] {
            let tool = try #require(WordToolCatalog.packDefinitions.first { $0.name == "wordcache_" + name })
            var arguments = ["pack_id": id]
            switch name {
            case "create_pack": arguments = ["document": document]

            case "list_packs": arguments = [:]

            case "update_pack":
                arguments["title"] = "Breakfast"
                arguments["icon"] = "fork.knife"

            case "add_cards": arguments["cards"] = [["word": "Tee", "translation": "tea"]]

            case "edit_card":
                arguments["index"] = 0
                arguments["card"] = ["word": "das Ei", "translation": "egg"]

            case "remove_cards": arguments["indices"] = [1]

            case "delete_pack": arguments["delete_words"] = true

            default: break
            }
            let input = CallTool.Parameters(name: tool.name, arguments: arguments)
            if ["remove_cards", "share_pack", "delete_pack"].contains(name) {
                let refusal = try await declined.call(input)
                #expect(refusal.isError == true)
                #expect(String(describing: refusal.content).contains("declined"))
            }
            let result = try await catalog.call(input)
            expectNoDifference(result.isError ?? false, false, name)
            let required = try #require(tool.outputSchema?.objectValue?["required"]?.arrayValue).compactMap(\.stringValue)
            let returned = try #require(result.structuredContent?.objectValue)
            expectNoDifference(Set(required).subtracting(returned.keys), [], name)
            if name == "create_pack" {
                id = try #require(returned["id"])
            }
            if name == "read_pack" {
                expectNoDifference(returned["title"], "Food")
                expectNoDifference(returned["color"], "mint")
            }
            if name == "share_pack" {
                let shared = try #require(try await self.vocabulary.sharedPack("01234abcDE"))
                expectNoDifference(shared.icon, .food)
                expectNoDifference(shared.color, .mint)
                try await self.vocabulary.revoke(shared, using: client)
            }
        }
        let packCount = try await self.database.read { try WordPack.fetchCount($0) }
        expectNoDifference(packCount, 0)
        let wordCount = try await self.database.read { try Word.fetchCount($0) }
        expectNoDifference(wordCount, 1)
    }
}
