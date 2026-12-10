import Foundation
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
    }

    let tools: WordTools

    /// Sent with `initialize`: what the server is and how its tools fit together.
    static let instructions = """
        WordCache is the person's vocabulary app: words they are learning, each with a translation, practised with \
        spaced repetition. These tools read and add to that vocabulary on this Mac; nothing is sent anywhere else. \
        Tools default to the language selected in the app; pass `language` (a BCP 47 code such as "de") for another. \
        There is no tool that deletes or edits a word: the person does that in the app.
        """

    static let definitions: [Tool] = [
        Tool(
            name: Name.addWord.rawValue,
            title: "Add a Word",
            description: """
                Saves one word or short phrase the person wants to learn to WordCache, with its translation, as a new \
                card. Leave `translation` out to have the Mac translate it on device; if that language pair isn't \
                installed the call fails and asks for `translation`. Fails without adding anything if the word is \
                already saved. The word then waits in the app as New until it is first practised.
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
            annotations: Tool.Annotations(
                readOnlyHint: false,
                destructiveHint: false,
                idempotentHint: false,
                openWorldHint: false,
            ),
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
            annotations: Tool.Annotations(
                readOnlyHint: false,
                destructiveHint: false,
                idempotentHint: false,
                openWorldHint: false,
            ),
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
        ),
    ]

    /// Runs a tool. What a tool can't do comes back as an error result the model can read and act on; only a tool
    /// that doesn't exist is a protocol error.
    func call(_ parameters: CallTool.Parameters) async throws -> CallTool.Result {
        guard let name = Name(rawValue: parameters.name) else {
            throw MCPError.invalidParams(
                "Unknown tool \"\(parameters.name)\". The tools are: \(Name.allCases.map(\.rawValue).joined(separator: ", "))."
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
            }
        } catch let error as DecodingError {
            return Self.failure("Invalid arguments for \(name.rawValue): \(Self.describe(error))")
        } catch {
            return Self.failure(error.localizedDescription)
        }
    }

    // MARK: Results

    private static func result(_ output: some Codable) throws -> CallTool.Result {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let text = String(decoding: try encoder.encode(output), as: UTF8.self)
        return try CallTool.Result(content: [.text(text: text, annotations: nil, _meta: nil)], structuredContent: output)
    }

    private static func failure(_ message: String) -> CallTool.Result {
        CallTool.Result(content: [.text(text: message, annotations: nil, _meta: nil)], isError: true)
    }

    // MARK: Arguments

    private static func decode<Input: Decodable>(_ parameters: CallTool.Parameters) throws -> Input {
        try JSONDecoder().decode(Input.self, from: JSONEncoder().encode(parameters.arguments ?? [:]))
    }

    private static func describe(_ error: DecodingError) -> String {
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

    private static let readOnly = Tool.Annotations(
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false,
    )

    private static let limit: Value = [
        "type": "integer",
        "minimum": .int(WordPage.limitRange.lowerBound),
        "maximum": .int(WordPage.limitRange.upperBound),
        "description": .string("How many words to return. Defaults to \(WordPage.defaultLimit)."),
    ]

    private static let offset: Value = [
        "type": "integer",
        "minimum": 0,
        "description": "How many words to skip: the `next_offset` of the previous page. Defaults to 0.",
    ]

    private static func schema(properties: [String: Value], required: [String] = []) -> Value {
        [
            "type": "object",
            "properties": .object(properties),
            "required": .array(required.map(Value.string)),
            "additionalProperties": false,
        ]
    }

    private static func string(_ description: String) -> Value {
        ["type": "string", "description": .string(description)]
    }

    private static func language(_ purpose: String) -> Value {
        Self.string("BCP 47 code of the language \(purpose), such as \"de\". Omit for the language selected in the app.")
    }

}
