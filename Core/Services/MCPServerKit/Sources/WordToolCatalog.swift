import Foundation
import LearningKit
import MCP

/// The tools as MCP describes and calls them: names, descriptions, argument schemas and hints, and the step from a
/// call's JSON to `WordTools` and back.
struct WordToolCatalog: Sendable {

    private enum Name: String, CaseIterable {
        case addWord = "wordcache_add_word"
        case searchWords = "wordcache_search_words"
        case listDueWords = "wordcache_list_due_words"
        case recordReview = "wordcache_record_review"
        case getStatistics = "wordcache_get_statistics"
        case listLanguages = "wordcache_list_languages"
    }

    let tools: WordTools
    var confirm: PackAction.Confirmation = { _ in false }
    var client = PackClient()

    /// Sent with `initialize`: what the server is and how its tools fit together.
    static let instructions = """
        WordCache is the person's vocabulary app: words they are learning, each with a translation, practised with \
        spaced repetition. These tools read and add to that vocabulary on this Mac. \
        Tools default to the language selected in the app; pass `language` (a BCP 47 code such as "de") for another, \
        and call wordcache_list_languages to see which there are. \
        Pack tools can edit packs. Removing cards, deleting a pack or sharing a link requires confirmation in the app.
        """

    static let definitions = wordDefinitions + packDefinitions
    static let wordDefinitions: [Tool] = [
        Tool(
            name: Name.addWord.rawValue,
            title: "Add a Word",
            description: """
                Saves one word or short phrase the person wants to learn to WordCache, with its translation, as a new \
                card. Leave `translation` out to have the Mac translate it on device; if that language pair isn't \
                installed the call fails and asks for `translation` (wordcache_list_languages says which are). Fails \
                without adding anything if the word is already saved. The word then waits in the app as New until it is first practised.
                """,
            inputSchema: Self.schema(
                properties: [
                    "term": Self.string("The word or phrase to learn, in the language being learned. Example: \"der Hund\"."),
                    "language": Self.language("the term is in"),
                    "translation": Self.string("The term's meaning in the person's language. Omit to translate on device."),
                    "translation_language": Self.string(
                        "BCP 47 code of the language of the translation. Omit for the one set in the app's Settings."
                    ),
                ],
                required: ["term"],
            ),
            annotations: Self.addsData,
            outputSchema: Self.word,
        ),
        Tool(
            name: Name.searchWords.rawValue,
            title: "Search Words",
            description: """
                Lists the words saved in WordCache for one language, newest first, optionally only those whose term \
                or translation contains `query` and only those at one `stage`. Archived words are left out. Returns \
                a page of words with `total`, `has_more` and `next_offset`.
                """,
            inputSchema: Self.schema(
                properties: [
                    "query": Self
                        .string(
                            "Text to find in the term or the translation, ignoring case and accents. Omit to list every word."
                        ),
                    "language": Self.language("to list words of"),
                    "stage": [
                        "type": "string",
                        "enum": ["new", "learning", "mastered"],
                        "description": "Only words at this stage: never practised, being learned, or remembered for about three weeks.",
                    ],
                    "limit": Self.limit,
                    "offset": Self.offset,
                ]
            ),
            annotations: Self.readOnly,
            outputSchema: Self.page,
        ),
        Tool(
            name: Name.listDueWords.rawValue,
            title: "List Due Words",
            description: """
                Lists the words of one language whose review falls due by the end of today, most overdue first, and \
                counts the new words still waiting for their first practice. Use it to see what the person should \
                practise today, or before recording reviews.
                """,
            inputSchema: Self.schema(
                properties: [
                    "language": Self.language("to list due words of"),
                    "limit": Self.limit,
                    "offset": Self.offset,
                ]
            ),
            annotations: Self.readOnly,
            outputSchema: Self.object([
                "language": Self.string("BCP 47 code of the language listed."),
                "due": Self.page,
                "new_words_waiting": Self.integer("Words never practised yet; a session introduces some of them each day."),
            ]),
        ),
        Tool(
            name: Name.recordReview.rawValue,
            title: "Record a Review",
            description: """
                Records that the person just tried to recall one word and either remembered it or forgot it, exactly \
                as a swipe in the app does: the word is rescheduled and the review counts in their statistics and \
                streak. Call it once per attempt, only for an answer the person actually gave; it can't be undone.
                """,
            inputSchema: Self.schema(
                properties: [
                    "word_id": Self.string("The `id` of the word, from wordcache_search_words or wordcache_list_due_words."),
                    "result": [
                        "type": "string",
                        "enum": ["remembered", "forgot"],
                        "description": "Whether the person recalled the word.",
                    ],
                ],
                required: ["word_id", "result"],
            ),
            annotations: Self.addsData,
            outputSchema: Self.object([
                "word": Self.word,
                "result": ["type": "string", "enum": ["remembered", "forgot"], "description": "The answer, as recorded."],
            ]),
        ),
        Tool(
            name: Name.getStatistics.rawValue,
            title: "Get Statistics",
            description: """
                Summarises learning in one language: words added, reviews and words mastered over the last week, \
                month or year; how many words are new, being learned and mastered now; how many are due now; the \
                share of reviews remembered; and the current streak in days.
                """,
            inputSchema: Self.schema(
                properties: [
                    "language": Self.language("to summarise"),
                    "period": [
                        "type": "string",
                        "enum": ["week", "month", "year"],
                        "description": "The last 7 days, 30 days or 12 months, ending today. Defaults to \"week\".",
                    ],
                ]
            ),
            annotations: Self.readOnly,
            outputSchema: Self.object(
                [
                    "language": Self.string("BCP 47 code of the language summarised."),
                    "period": Self.object([
                        "name": ["type": "string", "enum": ["week", "month", "year"], "description": "The period, ending today."],
                        "added": Self.integer("Words added in the period."),
                        "reviews": Self.integer("Reviews recorded in the period."),
                        "mastered": Self.integer("Words that became mastered in the period."),
                    ]),
                    "stages": Self.object([
                        "new": Self.integer("Words never practised."),
                        "learning": Self.integer("Words being learned."),
                        "mastered": Self.integer("Words remembered for about three weeks."),
                    ]),
                    "archived": Self.integer("Words taken out of practice."),
                    "due_now": Self.integer("Studied words whose review is due right now."),
                    "reviews_all_time": Self.integer("Every review ever recorded."),
                    "remembered_rate": [
                        "type": "number",
                        "minimum": 0,
                        "maximum": 1,
                        "description": "The share of all reviews answered \"remembered\". Absent before the first review.",
                    ],
                    "streak_days": Self.integer("Days in a row with a review, counted back from today."),
                ],
                optional: ["remembered_rate"],
            ),
        ),
        Tool(
            name: Name.listLanguages.rawValue,
            title: "List Languages",
            description: """
                Lists the languages WordCache has words in and the ones this Mac can translate on device, with how \
                many words each has and whether its translation is installed. Also says which language is selected \
                in the app. Use it to choose `language` for the other tools, and before wordcache_add_word to know \
                whether `translation` can be left out ("installed") or must be given.
                """,
            inputSchema: Self.schema(
                properties: [
                    "translation_language": Self.string(
                        "BCP 47 code of the language translations would be in. Omit for the one set in the app's Settings."
                    )
                ]
            ),
            annotations: Self.readOnly,
            outputSchema: Self.object([
                "selected_language": Self.string("BCP 47 code of the language the tools use when `language` is omitted."),
                "translation_language": Self.string("BCP 47 code of the language translations are in."),
                "languages": [
                    "type": "array",
                    "items": Self.object([
                        "code": Self.string("BCP 47 code, to pass as `language`."),
                        "name": Self.string("The language's name in English."),
                        "words": Self.integer("Words saved in it, archived ones left out."),
                        "on_device_translation": [
                            "type": "string",
                            "enum": ["installed", "not_installed", "unsupported"],
                            "description": """
                                "installed": wordcache_add_word can translate. "not_installed": the person must first \
                                download the language in the system's settings. "unsupported": always pass `translation`.
                                """,
                        ],
                    ]),
                ],
            ]),
        ),
    ]

    /// Runs a tool. What a tool can't do comes back as an error result the model can read and act on; only a tool
    /// that doesn't exist is a protocol error.
    func call(_ parameters: CallTool.Parameters) async throws -> CallTool.Result {
        if let pack = PackTool(rawValue: parameters.name) {
            return await self.callPack(pack, parameters)
        }
        guard let name = Name(rawValue: parameters.name) else {
            throw MCPError.invalidParams(
                "Unknown tool \"\(parameters.name)\". The tools are: \(Self.definitions.map(\.name).joined(separator: ", "))."
            )
        }

        do {
            switch name {
            case .addWord:
                return try Self.result(await self.tools.addWord(Self.decode(parameters)))
            case .searchWords:
                return try Self.result(await self.tools.searchWords(Self.decode(parameters)))
            case .listDueWords:
                return try Self.result(await self.tools.listDueWords(Self.decode(parameters)))
            case .recordReview:
                return try Self.result(await self.tools.recordReview(Self.decode(parameters)))
            case .getStatistics:
                return try Self.result(await self.tools.statistics(Self.decode(parameters)))
            case .listLanguages:
                return try Self.result(await self.tools.listLanguages(Self.decode(parameters)))
            }
        } catch let error as DecodingError {
            return Self.failure("Invalid arguments for \(name.rawValue): \(Self.describe(error))")
        } catch {
            return Self.failure(error.localizedDescription)
        }
    }

    // MARK: Results

    static func result(_ output: some Codable) throws -> CallTool.Result {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let text = String(decoding: try encoder.encode(output), as: UTF8.self)
        return try CallTool.Result(content: [.text(text: text, annotations: nil, _meta: nil)], structuredContent: output)
    }

    static func failure(_ message: String) -> CallTool.Result {
        CallTool.Result(content: [.text(text: message, annotations: nil, _meta: nil)], isError: true)
    }

    // MARK: Arguments

    static func decode<Input: Decodable>(_ parameters: CallTool.Parameters) throws -> Input {
        try JSONDecoder().decode(Input.self, from: JSONEncoder().encode(parameters.arguments ?? [:]))
    }

    static func describe(_ error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, _):
            "`\(key.stringValue)` is required."
        case .typeMismatch(_, let context), .valueNotFound(_, let context):
            "`\(context.codingPath.map(\.stringValue).joined(separator: "."))` has the wrong type. \(context.debugDescription)"
        case .dataCorrupted(let context):
            context.debugDescription
        @unknown default:
            error.localizedDescription
        }
    }

    // MARK: Schemas

    static let readOnly = Tool.Annotations(
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false,
    )

    /// Adds a word or a review: not read-only, and a second call adds a second one.
    static let addsData = Tool.Annotations(
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: false,
        openWorldHint: false,
    )

    static let limit: Value = [
        "type": "integer",
        "minimum": .int(WordPage.limitRange.lowerBound),
        "maximum": .int(WordPage.limitRange.upperBound),
        "description": .string("How many words to return. Defaults to \(WordPage.defaultLimit)."),
    ]

    static let offset: Value = [
        "type": "integer",
        "minimum": 0,
        "description": "How many words to skip: the `next_offset` of the previous page. Defaults to 0.",
    ]

    static func schema(properties: [String: Value], required: [String] = []) -> Value {
        [
            "type": "object",
            "properties": .object(properties),
            "required": .array(required.map(Value.string)),
            "additionalProperties": false,
        ]
    }

    static func string(_ description: String) -> Value {
        ["type": "string", "description": .string(description)]
    }

    static func integer(_ description: String) -> Value {
        ["type": "integer", "description": .string(description)]
    }

    /// An object in a result. Every property is always there unless it is named optional.
    static func object(_ properties: [String: Value], optional: Set<String> = []) -> Value {
        [
            "type": "object",
            "properties": .object(properties),
            "required": .array(properties.keys.filter { !optional.contains($0) }.sorted().map(Value.string)),
        ]
    }

    static let word = Self.object(
        [
            "id": Self.string("The word's id, to pass as `word_id`."),
            "term": Self.string("The word or phrase being learned."),
            "translation": Self.string("Its meaning in the person's language."),
            "language": Self.string("BCP 47 code of the term's language."),
            "translation_language": Self.string("BCP 47 code of the translation's language."),
            "stage": [
                "type": "string",
                "enum": ["new", "learning", "mastered"],
                "description": "Never practised, being learned, or remembered for about three weeks.",
            ],
            "due_at": Self.string("When the next review is due, ISO 8601. Absent until the word has been practised once."),
            "created_at": Self.string("When the word was added, ISO 8601."),
            "reviews": Self.integer("How many times the word has been reviewed."),
            "lapses": Self.integer("How many times it was forgotten after being learned."),
        ],
        optional: ["due_at"],
    )

    static let page = Self.object(
        [
            "total": Self.integer("Every word that matches, on all pages."),
            "offset": Self.integer("How many words were skipped."),
            "has_more": ["type": "boolean", "description": "Whether another page follows."],
            "next_offset": Self.integer("Pass as `offset` for the next page. Absent on the last page."),
            "words": ["type": "array", "items": Self.word],
        ],
        optional: ["next_offset"],
    )

    static func language(_ purpose: String) -> Value {
        Self.string("BCP 47 code of the language \(purpose), such as \"de\". Omit for the language selected in the app.")
    }

}
