import Foundation

/// A first word to pick, so nobody has to think of one.
struct StarterWord: Identifiable, Hashable {

    let term: String

    let translation: String

    var id: String {
        self.term
    }

}

enum StarterWords {

    /// The same six words in each language, keyed by language code.
    private static let words: [String: [String]] = [
        "en": ["butterfly", "sunrise", "whisper", "lighthouse", "cozy", "journey"],
        "es": ["mariposa", "amanecer", "susurro", "faro", "acogedor", "viaje"],
        "ru": ["бабочка", "рассвет", "шёпот", "маяк", "уютный", "путешествие"],
        "de": ["Schmetterling", "Sonnenaufgang", "Flüstern", "Leuchtturm", "gemütlich", "Reise"],
        "fr": ["papillon", "lever du soleil", "murmure", "phare", "douillet", "voyage"],
        "it": ["farfalla", "alba", "sussurro", "faro", "accogliente", "viaggio"],
        "pt": ["borboleta", "nascer do sol", "sussurro", "farol", "aconchegante", "viagem"],
        "uk": ["метелик", "світанок", "шепіт", "маяк", "затишний", "подорож"],
    ]

    /// Words of the learned language with their translations; empty when either language isn't covered.
    static func words(learned: Locale.Language, translation: Locale.Language) -> [StarterWord] {
        guard let learnedCode = learned.languageCode?.identifier,
              let translationCode = translation.languageCode?.identifier,
              learnedCode != translationCode,
              let terms = self.words[learnedCode],
              let translations = self.words[translationCode] else {
            return []
        }

        return zip(terms, translations).map { StarterWord(term: $0, translation: $1) }
    }

}
