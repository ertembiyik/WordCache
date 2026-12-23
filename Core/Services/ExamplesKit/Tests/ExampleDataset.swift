import Foundation
import LearningKit
import Testing
@testable import ExamplesKit

private final class TestBundle { }

struct ExampleInput: Codable, Sendable {
    let language: String
    let term: String
    let gloss: String

    var matcher: WordMatcher {
        WordMatcher(language: self.language, term: self.term)
    }

    static func load(_ name: String) throws -> [Self] {
        let root = try #require(Bundle(for: TestBundle.self).resourceURL)
        let text = try String(contentsOf: root.appending(path: name + ".tsv"), encoding: .utf8)
        let words = try text.split(separator: "\n").dropFirst().map { row in
            let fields = row.components(separatedBy: "\t")
            try #require(fields.count == 3)
            return Self(language: fields[0], term: fields[1], gloss: fields[2])
        }
        try #require(words.count == 120)
        try #require(Set(words.map { $0.language + "\t" + $0.term }).count == 120)
        try #require(Dictionary(grouping: words, by: \.language).values.allSatisfy { $0.count == 8 })
        return words
    }
}
