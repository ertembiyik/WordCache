public import Foundation

public struct WordMatcher: Sendable {
    public init(language: String, term: String) {
        self.language = language
        self.term = term
    }

    let language: String
    let term: String

    private static let optionalPrefixes: [String: Set<String>] = [
        "da": ["at"],
        "de": ["der", "die", "das"],
        "en": ["the", "a", "an", "to"],
        "es": ["el", "la", "los", "las"],
        "fr": ["le", "la", "les", "l"],
        "it": ["il", "la", "lo", "l", "gli"],
        "nb": ["å"],
        "nl": ["de", "het"],
        "pt": ["a", "o"],
        "sv": ["att"],
    ]

    public func containsWord(in sentence: String) -> Bool {
        let target = self.normalize(self.term)
        let text = self.normalize(sentence)
        guard !target.isEmpty,
              !text.contains(where: \.isNewline),
              !text.dropLast().contains(where: { ".?!。？！".contains($0) }) else {
            return false
        }
        return self.range(in: sentence) != nil
    }

    /// Returns `sentence` with the matched occurrence of `term` strongly emphasized, used identically on iOS, macOS and watchOS.
    public func highlighted(in sentence: String) -> AttributedString {
        var text = AttributedString(sentence)
        if let match = self.range(in: sentence), let range = Range(match, in: text) {
            text[range].inlinePresentationIntent = .stronglyEmphasized
        }
        return text
    }

    public func range(in sentence: String) -> Range<String.Index>? {
        let target = self.normalize(self.term)
        guard !target.isEmpty else {
            return nil
        }
        if self.language == "zh" || self.language == "ja" {
            if self.language == "ja", target.count >= 3, target.hasSuffix("る") {
                for suffix in ["る", "た", "て", "ました", "ます", "ない"] {
                    if let range = sentence.range(of: target.dropLast() + suffix) {
                        return range
                    }
                }
                return nil
            }
            return sentence.range(of: target, options: .caseInsensitive)
        }

        let parts = self.tokens(target)
        guard let first = parts.first else {
            return nil
        }
        let original = self.tokens(sentence)
        // Keep indices in the original sentence even when case folding changes its length.
        let tokens = original.map { self.normalize(String($0))[...] }
        let optional = parts.count > 1 && Self.optionalPrefixes[self.language]?.contains(String(first)) == true
        for offset in 0...(optional ? 1 : 0) {
            let phrase = parts.dropFirst(offset)
            for start in tokens.indices.dropLast(phrase.count - 1) {
                if zip(phrase, tokens[start...]).allSatisfy({ self.matches($0, token: $1) }) {
                    return original[start].startIndex..<original[start + phrase.count - 1].endIndex
                }
            }
        }
        return nil
    }

    private func normalize(_ string: String) -> String {
        string.precomposedStringWithCanonicalMapping.lowercased(with: Locale(identifier: self.language))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func tokens(_ string: String) -> [Substring] {
        string.split { !$0.isLetter && !$0.isNumber }
    }

    private func matches(_ word: Substring, token: Substring) -> Bool {
        if token == word {
            return true
        }
        switch self.language {
        case "ko":
            return token.hasPrefix(word) && ["을", "를", "은", "는", "이", "가", "에", "에서", "도", "와", "과"]
                .contains(token.dropFirst(word.count))

        case "da", "nb", "sv":
            if word == "sig" || word == "seg" {
                switch self.language {
                case "sv": return ["mig", "dig", "oss", "er"].contains(token)
                case "da": return ["mig", "dig", "os", "jer"].contains(token)
                default: return ["meg", "deg", "oss", "dere"].contains(token)
                }
            }
            if word.count >= 4, word.hasSuffix("e") || word.hasSuffix("a") {
                let stem = word.dropLast()
                if token.hasPrefix(stem), ["r", "er", "ar", "de", "te", "t"].contains(token.dropFirst(stem.count)) {
                    return true
                }
            }
            return token == word + "t"

        case "it":
            if word.count >= 6, word.hasSuffix("rsi") {
                return token.dropLast(2) == word.dropLast(2) && ["mi", "ti", "ci", "vi"].contains(token.suffix(2))
            }
            return false

        case "fr":
            if word == "se" {
                return ["me", "te", "nous", "vous", "m", "t", "s"].contains(token)
            }
            return word.count >= 4 && [word + "e", word + "s", word + "es"].contains(token)

        case "en":
            if word == "be" {
                return ["is", "am", "are", "was", "were", "been"].contains(token)
            }
            return word.count >= 4 && [word + "s", word + "ed", word + "ing"].contains(token)

        case "tr":
            if word.hasSuffix("mek") || word.hasSuffix("mak") {
                let stem = word.dropLast(3)
                return stem.count >= 3 && token.hasPrefix(stem) && [
                    "iyorum",
                    "ıyorum",
                    "uyorum",
                    "üyorum",
                    "dim",
                    "dım",
                    "tim",
                    "tım",
                ].contains(token.dropFirst(stem.count))
            }
            return word.count >= 4 && token.hasPrefix(word) && ["ım", "im", "ımı", "imi", "ı", "i", "a", "e", "da", "de"]
                .contains(token.dropFirst(word.count))

        default:
            return false
        }
    }
}
