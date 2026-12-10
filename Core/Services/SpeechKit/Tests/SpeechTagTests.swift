import Foundation
import Testing
@testable import SpeechKit

@Suite(.timeLimit(.minutes(1)))
struct SpeechTagTests {

    @Test
    func `Voices are looked up by language and its likely region`() {
        #expect(Locale.Language(identifier: "en").speechTag == "en-US")
        #expect(Locale.Language(identifier: "en-GB").speechTag == "en-GB")
        #expect(Locale.Language(identifier: "de").speechTag == "de-DE")
    }

}
