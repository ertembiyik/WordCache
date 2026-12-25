import CustomDump
import Foundation
import Testing
@testable import WordModelKit

@Suite(.timeLimit(.minutes(1)))
struct WordPackDocumentTests {
    private let valid = #"{"wordcache":1,"title":" Kitchen ","learn":"de","speak":"en","extra":42,"cards":[{"word":"Brot","translation":"bread","unknown":false}]}"#

    @Test
    func decode() throws {
        let document = try WordPackDocument.decode(Data(self.valid.utf8))
        expectNoDifference(document.title, "Kitchen")
        expectNoDifference(document.cards, [.init(word: "Brot", translation: "bread")])
        expectNoDifference(try WordPackDocument.decode(document.data()), document)
        #expect(throws: WordPackDocument.Failure.oversized) {
            try WordPackDocument.decode(Data(repeating: 32, count: 262145))
        }
    }

    @Test
    func limits() throws {
        let base = try #require(try JSONSerialization.jsonObject(with: Data(self.valid.utf8)) as? [String: Any])
        let long = String(repeating: "a", count: 301)
        let card = ["word": "a", "translation": "b"]
        let invalid: [String: [Any]] = [
            "wordcache": [0, 2, true, "1"],
            "title": [" ", String(long.prefix(81))],
            "author": ["", String(long.prefix(61))],
            "learn": ["a", "en_AU", String(long.prefix(36))],
            "speak": ["", "de!"],
            "reminders": [["24:00"], ["00:60"], ["9:00"], ["09:00", "12:00", "17:00"]],
            "cards": [[], Array(repeating: card, count: 501), [["word": "a"]], [["translation": "b"]]],
        ]
        for (key, values) in invalid {
            for value in values {
                var object = base
                object[key] = value
                let data = try JSONSerialization.data(withJSONObject: object)
                #expect(throws: (any Error).self) { try WordPackDocument.decode(data) }
            }
        }
        for key in ["word", "translation", "example", "exampleTranslation"] {
            for value in ["", long] {
                var object = base
                var item = card
                item["example"] = "test"
                item[key] = value
                object["cards"] = [item]
                let data = try JSONSerialization.data(withJSONObject: object)
                #expect(throws: WordPackDocument.Failure.invalid) { try WordPackDocument.decode(data) }
            }
        }
        #expect(throws: WordPackDocument.Failure.invalid) {
            try WordPackDocument.Card(word: "a", translation: "b", exampleTranslation: "only").validate()
        }
        let max = WordPackDocument.Card(
            word: String(long.prefix(200)),
            translation: String(long.prefix(200)),
            example: String(long.prefix(300)),
            exampleTranslation: String(long.prefix(300)),
        )
        try max.validate()
        #expect(throws: WordPackDocument.Failure.oversized) {
            try WordPackDocument(title: "a", learn: "de", speak: "en", cards: Array(repeating: max, count: 500))
        }
    }

    @Test(arguments: ["", " ", "\n \t", "Anna", " Anna B "])
    func `Whatever is typed as the author makes a valid pack`(text: String) throws {
        let author = WordPack.author(typed: text)
        let document = try WordPackDocument(
            title: "Food",
            author: author,
            learn: "de",
            speak: "en",
            cards: [.init(word: "Ei", translation: "egg")],
        )
        expectNoDifference(document.author, text.contains("Anna") ? text : nil)
    }
}
