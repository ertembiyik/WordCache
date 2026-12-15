import CustomDump
import Foundation
import Testing
import Translation
@testable import CaptureKit

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct CaptureDraftTests {

    private let english = Locale.Language(identifier: "en")
    private let russian = Locale.Language(identifier: "ru")

    @Test
    func `reverse typing`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit(" привет ", in: .output)
        let token = try #require(draft.typingID)
        draft.typingPaused(id: token)
        let request = try #require(draft.request)
        expectNoDifference(request.text, "привет")
        expectNoDifference(request.configuration.source, self.russian)
        expectNoDifference(request.configuration.target, self.english)
        draft.finish(request, translation: "hello")
        #expect(draft.canAdd)
        expectNoDifference(draft.term, "hello")
        expectNoDifference(draft.translation, " привет ")
        #expect(draft.typingID == nil)
        #expect(draft.request == nil)
    }

    @Test
    func `switch fields during translation`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.edit("кошка", in: .output, automatic: false)
        let second = try #require(draft.request)
        draft.finish(first, translation: "привет")
        #expect(!draft.canAdd)
        expectNoDifference(draft[.output], "кошка")
        draft.finish(second, translation: "cat")
        expectNoDifference(draft.term, "cat")
        #expect(draft.canAdd)
    }

    @Test
    func `swap while dictated word is translating`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let original = try #require(draft.request)
        draft.swapDirection()
        let active = try #require(draft.request)
        expectNoDifference(draft.language(for: .input), self.russian)
        expectNoDifference(draft.language(for: .output), self.english)
        expectNoDifference(active.field, .output)
        expectNoDifference(active.configuration.source, self.english)
        draft.finish(original, translation: "stale")
        #expect(!draft.canAdd)
        draft.finish(active, translation: "привет")
        expectNoDifference(draft.term, "hello")
        expectNoDifference(draft.translation, "привет")
        draft.edit("пока", in: .input, automatic: false)
        let next = try #require(draft.request)
        expectNoDifference(next.configuration.source, self.russian)
        draft.finish(next, translation: "bye")
        expectNoDifference(draft.term, "bye")
        expectNoDifference(draft.translation, "пока")
    }

    @Test
    func `language change and clearing a generated result`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input)
        let stale = try #require(draft.typingID)
        draft.edit("молоко", in: .output, automatic: false)
        let old = try #require(draft.request)
        let german = Locale.Language(identifier: "de")
        draft.selectInputLanguage(german)
        let current = try #require(draft.request)
        expectNoDifference(current.configuration.source, self.russian)
        expectNoDifference(current.configuration.target, german)
        draft.typingPaused(id: stale)
        draft.finish(old, translation: "milk")
        expectNoDifference(draft.request?.id, current.id)
        draft.finish(current, translation: "Milch")
        expectNoDifference(draft.term, "Milch")
        draft.edit("", in: .output)
        expectNoDifference(draft.term, "")
        #expect(!draft.canAdd)
    }

    @Test
    func `manual entry without language assets`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.finish(first, translation: nil)
        draft.edit("привет", in: .output, automatic: false)
        let second = try #require(draft.request)
        draft.finish(second, translation: nil)
        #expect(draft.canAdd)
        expectNoDifference(draft.term, "hello")
        expectNoDifference(draft.translation, "привет")
    }

    @Test
    func `keyboard matching`() {
        let keyboards = ["en-GB", "ru-RU", "en-US", "zh-Hans", "zh-Hant"]
        expectNoDifference(self.english.preferredKeyboard(in: keyboards), "en-US")
        expectNoDifference(self.russian.preferredKeyboard(in: keyboards), "ru-RU")
        expectNoDifference(Locale.Language(identifier: "zh-TW").preferredKeyboard(in: keyboards), "zh-Hant")
        #expect(Locale.Language(identifier: "de").preferredKeyboard(in: keyboards) == nil)
    }
}
