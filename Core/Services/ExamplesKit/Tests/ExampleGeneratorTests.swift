import CustomDump
import Foundation
import LearningKit
import Testing
@testable import ExamplesKit

@Suite(.timeLimit(.minutes(1)))
struct ExampleGeneratorTests {
    @Test
    func `highlighted phrases`() throws {
        for (language, term, sentence, match) in [
            ("en", "feel reluctant to", "I feel reluctant to ask for help.", "feel reluctant to"),
            ("en", "to be on the fence", "We are on the fence.", "are on the fence"),
            ("de", "der Schlüssel", "Ich brauche den Schlüssel.", "Schlüssel"),
            ("ja", "諦める", "試合を諦めました。", "諦めました"),
            ("en", "art", "A party for ART students.", "ART"),
            ("tr", "ışık", "IŞIK açık.", "IŞIK"),
        ] {
            let range = try #require(WordMatcher(language: language, term: term).range(in: sentence))
            expectNoDifference(String(sentence[range]), match)
        }
    }

    @Test
    func datasets() throws {
        let original = try ExampleInput.load("original")
        let fresh = try ExampleInput.load("fresh")
        #expect(Set(original.map(\.term)).isDisjoint(with: fresh.map(\.term)))
        for input in original + fresh {
            #expect(input.matcher.containsWord(in: input.term), "\(input.term)")
            #expect(!input.matcher.containsWord(in: "…"))
        }
    }

    @Test
    func `rejected examples`() {
        for (code, word, sentence) in [
            ("de", "Bescheid sagen", "Kannst du mir Bescheid geben?"),
            ("de", "Bescheid sagen", "Mutter sagte, sie müsse Bescheid geben."),
            ("de", "Bescheid sagen", "Sie hat Bescheid gegeben."),
            ("de", "aufhören", "Wir hören die Musik."),
            ("nl", "opstaan", "De zon komt op."),
            ("nl", "uitwaaien", "Waarom waait het zo hard vandaag?"),
            ("nl", "uitwaaien", "De wind waait hard. Ik ga uitwaaien."),
            ("pt", "dar um jeito", "Preciso de um jeito de chegar ao mercado sem o carro."),
            ("it", "l'abbiocco", "Mi sento stanco dopo l'abbocco."),
            ("tr", "kolay gelsin", "Bugün iş çok zor."),
            ("tr", "söz vermek", "Bugün hediye vereceğim."),
            ("da", "tak for mad", "Vi er taknemmelige for maden."),
            ("en", "to forget", "I cannot remember the name."),
            ("en", "to put off", "I put it on the shelf."),
            ("en", "the lid", "Slide it over here."),
            ("vi", "cái ô", "Tôi đi ô tô."),
            ("vi", "vẫn", "Vân ở đây."),
            ("vi", "bỏ cuộc", "Tôi không thể tiếp tục. Tôi đã bỏ cuộc."),
            ("zh", "雨伞", "今天下雨，拿伞吧。"),
            ("zh", "雨伞", "没有伞，出门很危险。"),
            ("zh", "辛苦了", "今天工作很辛苦。"),
            ("ja", "諦める", "試験をやめました。"),
            ("ko", "눈", "첫눈에 반했어요."),
            ("ko", "빌리다", "책을 빌려줄 수 있을까요?"),
            ("ko", "빌리다", "책을 빌려 줄 수 있을까요?"),
        ] {
            #expect(!WordMatcher(language: code, term: word).containsWord(in: sentence), "\(word): \(sentence)")
        }
    }

    @Test
    func `accepted examples`() {
        for (code, word, sentence) in [
            ("de", "der Schlüssel", "Ich brauche den Schlüssel."),
            ("da", "at skynde sig", "Vi skal skynde os nu."),
            ("nb", "å glede seg til", "Jeg gleder meg til helgen."),
            ("fr", "se méfier de", "Je dois me méfier de lui."),
            ("it", "accorgersi di", "Devo accorgermi di un errore."),
            ("en", "to be on the fence", "We are on the fence."),
            ("ja", "諦める", "試合を諦めました。"),
            ("ko", "영수증", "식당에서 영수증을 받았다."),
            ("vi", "vẫn", "Tôi vẫn làm việc mỗi ngày."),
            ("zh", "充电器", "我用充电器给手机充电。"),
        ] {
            #expect(WordMatcher(language: code, term: word).containsWord(in: sentence), "\(word): \(sentence)")
        }
    }

    @Test
    func `first accepted after all checks`() async throws {
        let generator = ExampleGenerator(code: "en", term: "dog", gloss: "Hund", glossCode: "de")
        var checked = [String]()
        let selected = try await generator.pick(["Cat!", "A dog.", "My dog.", "Your dog."]) { sentence in
            checked.append(sentence)
            return sentence != "A dog."
        }
        expectNoDifference(checked, ["A dog.", "My dog.", "Your dog."])
        expectNoDifference(selected, "My dog.")
        await #expect(throws: CancellationError.self) {
            try await generator.pick(["A dog.", "My dog."]) { sentence in
                if sentence == "My dog." {
                    throw CancellationError()
                }
                return true
            }
        }
    }
}
