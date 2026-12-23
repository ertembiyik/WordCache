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
        expectNoDifference(draft.primaryAction, .add(enabled: false))
        draft.edit(" привет ", in: .output)
        expectNoDifference(draft.primaryAction, .translate(field: .output))
        let token = try #require(draft.typingID)
        draft.typingPaused(id: token)
        expectNoDifference(draft.primaryAction, .translating)
        let request = try #require(draft.request)
        expectNoDifference(request.mode, .fill)
        expectNoDifference(request.text, "привет")
        expectNoDifference(request.configuration.source, self.russian)
        expectNoDifference(request.configuration.target, self.english)
        draft.finish(request, translation: "hello")
        #expect(draft.canAdd)
        #expect(draft.suggestion == nil)
        expectNoDifference(draft.primaryAction, .add(enabled: true))
        expectNoDifference(draft.term, "hello")
        expectNoDifference(draft.translation, " привет ")
        #expect(draft.typingID == nil)
        #expect(draft.request == nil)
    }

    @Test
    func `editing translation locks custom text and later source edits offer a non-blocking suggestion`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("dog", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.finish(first, translation: "собака")
        #expect(draft.canAdd)

        // Customizing the generated translation must not overwrite "dog" or trigger a translation.
        draft.edit("пёс", in: .output)
        #expect(draft.typingID == nil)
        #expect(draft.request == nil)
        #expect(draft.suggestion == nil)
        #expect(draft.canAdd)
        expectNoDifference(draft.term, "dog")
        expectNoDifference(draft.translation, "пёс")

        // Editing the top word runs a quiet background suggestion without blocking Add Word or overwriting "пёс".
        draft.edit("cat", in: .input)
        let typingToken = try #require(draft.typingID)
        expectNoDifference(draft.primaryAction, .add(enabled: true))
        draft.typingPaused(id: typingToken)
        let suggestRequest = try #require(draft.request)
        expectNoDifference(suggestRequest.mode, .suggest)
        expectNoDifference(draft.primaryAction, .add(enabled: true))

        draft.finish(suggestRequest, translation: "кот")
        expectNoDifference(draft.term, "cat")
        expectNoDifference(draft.translation, "пёс")
        expectNoDifference(draft.suggestion, CaptureDraft.Suggestion(field: .output, text: "кот"))

        // Tapping the suggestion applies it and restores normal auto-translation for future source edits.
        let applied = draft.applySuggestion()
        #expect(applied)
        expectNoDifference(draft.translation, "кот")
        #expect(draft.suggestion == nil)

        draft.edit("bird", in: .input)
        expectNoDifference(draft.translation, "")
        expectNoDifference(draft.primaryAction, .translate(field: .input))
    }

    @Test
    func `redundant suggestion matching custom text stays hidden`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("dgo", in: .input)
        draft.edit("собака", in: .output)
        #expect(draft.canAdd)

        draft.edit("dog", in: .input)
        let token = try #require(draft.typingID)
        draft.typingPaused(id: token)
        let request = try #require(draft.request)
        draft.finish(request, translation: "Собака")
        #expect(draft.suggestion == nil)
        expectNoDifference(draft.translation, "собака")
    }

    @Test
    func `typing a custom translation while translating cancels the pending request`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.edit("привет", in: .output)
        #expect(draft.request == nil)
        #expect(draft.typingID == nil)
        #expect(draft.canAdd)

        // Late completion from the cancelled first request is dropped.
        draft.finish(first, translation: "здравствуйте")
        expectNoDifference(draft.term, "hello")
        expectNoDifference(draft.translation, "привет")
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
        draft.edit("пока", in: .output, automatic: false)
        let next = try #require(draft.request)
        expectNoDifference(next.configuration.source, self.english)
        draft.finish(next, translation: "bye")
        expectNoDifference(draft.term, "пока")
        expectNoDifference(draft.translation, "bye")
    }

    @Test
    func `language change retranslates an auto-generated result and clearing clears generated side`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("молоко", in: .output, automatic: false)
        let old = try #require(draft.request)
        let german = Locale.Language(identifier: "de")
        draft.selectInputLanguage(german)
        let current = try #require(draft.request)
        expectNoDifference(current.configuration.source, self.russian)
        expectNoDifference(current.configuration.target, german)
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
        expectNoDifference(draft.primaryAction, .translate(field: .input))
        draft.edit("привет", in: .output)
        #expect(draft.request == nil)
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

    #if os(iOS)
    @Test
    func `suggested keyboard input mode resolves even for unadded locales`() {
        let mode = KeyboardInputMode.suggestedMode(for: Locale(identifier: "ja_JP"))
        #expect(mode != nil)
    }
    #endif
}
