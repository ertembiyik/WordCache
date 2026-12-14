import Foundation

struct WordMatcher: Sendable {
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

    func containsWord(in sentence: String) -> Bool {
        let target = self.normalize(self.term)
        let text = self.normalize(sentence)
        guard !target.isEmpty,
              !text.contains(where: \.isNewline),
              !text.dropLast().contains(where: { ".?!。？！".contains($0) }) else {
            return false
        }
        switch self.language {
        case "zh":
            return text.contains(target)

        case "ja":
            if target.count >= 3, target.hasSuffix("る") {
                return ["る", "た", "て", "ます", "ました", "ない"].contains { text.contains(target.dropLast() + $0) }
            }
            return text.contains(target)

        default:
            break
        }

        var parts = self.tokens(target)[...]
        guard let first = parts.first else {
            return false
        }
        if parts.count > 1, Self.optionalPrefixes[self.language]?.contains(String(first)) == true {
            parts = parts.dropFirst()
        }
        let tokens = self.tokens(text)
        guard tokens.count >= parts.count else {
            return false
        }
        return tokens.indices.dropLast(parts.count - 1).contains { start in
            zip(parts, tokens[start...]).allSatisfy { self.matches($0, token: $1) }
        }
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
