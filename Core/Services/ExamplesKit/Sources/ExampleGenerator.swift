import Foundation
import FoundationModels

@Generable
struct Candidates {
    @Guide(description: "Different example sentences in the learned language, each using the word", .count(5))
    var sentences: [String]
}

@Generable
struct Verdict {
    @Guide(
        description: "true only if the sentence is fully grammatical, sounds like something a native speaker would say, and uses the word with the given meaning"
    ) var correct: Bool
}

struct ExampleGenerator: Sendable {
    let code: String
    let term: String
    let gloss: String
    let glossCode: String

    private static func name(_ code: String) -> String {
        switch code {
        case "zh": "Chinese (Simplified)"
        case "nb": "Norwegian"
        default: Locale(identifier: "en").localizedString(forLanguageCode: code) ?? code
        }
    }

    static var supportedCodes: Set<String> {
        Set(SystemLanguageModel.default.supportedLanguages.compactMap { $0.languageCode?.identifier })
    }

    func generate() async throws -> String? {
        guard SystemLanguageModel.default.isAvailable,
              Self.supportedCodes.contains(self.code),
              !self.term.isEmpty,
              self.term.count <= 100,
              self.gloss.count <= 200 else {
            return nil
        }
        let language = Self.name(self.code)
        let meaning = Self.name(self.glossCode)
        let options = GenerationOptions(temperature: 0.0)
        let session =
            LanguageModelSession(
                instructions: "You write example sentences for a language learner at level A2. Write only in \(language). Each sentence is simple, everyday, 4 to 9 words, grammatical, and uses the given word in its common meaning, inflected as needed."
            )
        let candidates = try await session.respond(
            to: "Word (\(language)): \(self.term). Meaning in \(meaning): \(self.gloss).",
            generating: Candidates.self,
            options: options,
        ).content.sentences
        return try await self.pick(candidates) { sentence in
            let judge =
                LanguageModelSession(
                    instructions: "You are a strict \(language) teacher checking one sentence written for learners. Reject anything with a grammar mistake, a wrong word form, a phrase a native speaker would not say, or the word used with a different meaning. \(Self.notes[self.code] ?? "")"
                )
            return try await judge.respond(
                to: "Word: \(self.term) (meaning: \(self.gloss)). Sentence: \(sentence)",
                generating: Verdict.self,
                options: options,
            ).content.correct
        }
    }

    func pick(_ candidates: [String], accept: (String) async throws -> Bool) async throws -> String? {
        let matcher = WordMatcher(language: self.code, term: self.term)
        var first: String?
        // Complete every check: a later refusal invalidates the whole response.
        for sentence in candidates where matcher.containsWord(in: sentence) {
            try Task.checkCancellation()
            if try await accept(sentence), first == nil {
                first = sentence
            }
        }
        return first
    }

    private static let notes: [String: String] = [
        "de": "Nouns keep the right article and case. Separable verbs split in main clauses (Ich höre auf). Reflexive verbs keep their pronoun.",
        "es": "A person as direct object takes the personal a (Echo de menos a mi madre). Reflexive pronouns agree with the subject.",
        "fr": "Elide before a vowel (d'hier, l'ami, j'ai). Reflexive pronouns agree with the subject. Put a space before ? and !.",
        "it": "Reflexive pronouns agree with the subject (dobbiamo alzarci). Articles agree in gender and number.",
        "pt": "Reflexive and object pronouns are placed as a native speaker would. Contractions are used (do, na, pelo).",
        "tr": "Each verb takes its own case on the object (birini özlemek, birine söz vermek). Suffixes follow vowel harmony.",
        "ja": "Use the polite です/ます form. Use natural collocations and the right particles. No romaji.",
        "ko": "Use the polite 해요 form. Use the right particles. No romanisation.",
        "zh": "Use simplified characters and the right measure words. No pinyin.",
        "nl": "Verb second in main clauses. Separable verbs split (Ik sta om zes uur op). Right article: de or het.",
        "sv": "Verb second in main clauses. Definite forms use the suffix (huset, bilen).",
        "da": "Verb second in main clauses. Definite forms use the suffix (huset, bilen).",
        "nb": "Verb second in main clauses. Definite forms use the suffix (huset, bilen).",
        "vi": "Use the right classifiers and natural word order. Keep all tone marks.",
        "en": "Use contractions where a speaker would.",
    ]
}
