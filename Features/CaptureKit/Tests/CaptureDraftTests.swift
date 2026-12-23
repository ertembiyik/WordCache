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
    func `editing either side suggests the other quietly without blocking or overwriting`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("dog", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.finish(first, translation: "собака")
        #expect(draft.canAdd)

        // Editing the translation to a different meaning suggests an updated top word without overwriting "dog".
        draft.edit("кошка", in: .output)
        let reverseToken = try #require(draft.typingID)
        expectNoDifference(draft.primaryAction, .add(enabled: true))
        draft.typingPaused(id: reverseToken)
        let reverseSuggest = try #require(draft.request)
        expectNoDifference(reverseSuggest.mode, .suggest)
        expectNoDifference(reverseSuggest.field, .output)
        expectNoDifference(draft.primaryAction, .add(enabled: true))

        draft.finish(reverseSuggest, translation: "cat")
        expectNoDifference(draft.term, "dog")
        expectNoDifference(draft.translation, "кошка")
        expectNoDifference(draft.suggestion, CaptureDraft.Suggestion(field: .input, text: "cat"))

        // Editing the top word instead replaces the suggestion with one for the bottom translation.
        draft.edit("bird", in: .input)
        #expect(draft.suggestion == nil)
        let forwardToken = try #require(draft.typingID)
        expectNoDifference(draft.primaryAction, .add(enabled: true))
        draft.typingPaused(id: forwardToken)
        let forwardSuggest = try #require(draft.request)
        expectNoDifference(forwardSuggest.mode, .suggest)
        expectNoDifference(forwardSuggest.field, .input)
        draft.finish(forwardSuggest, translation: "птица")
        expectNoDifference(draft.term, "bird")
        expectNoDifference(draft.translation, "кошка")
        expectNoDifference(draft.suggestion, CaptureDraft.Suggestion(field: .output, text: "птица"))

        // Accepting a suggestion confirms that text; later edits keep suggesting rather than wiping it out.
        let applied = draft.applySuggestion()
        #expect(applied)
        expectNoDifference(draft.translation, "птица")
        #expect(draft.suggestion == nil)

        draft.edit("fish", in: .input)
        expectNoDifference(draft.translation, "птица")
        expectNoDifference(draft.primaryAction, .add(enabled: true))
        let afterAcceptToken = try #require(draft.typingID)
        draft.typingPaused(id: afterAcceptToken)
        let afterAcceptRequest = try #require(draft.request)
        expectNoDifference(afterAcceptRequest.mode, .suggest)
        draft.finish(afterAcceptRequest, translation: "рыба")
        expectNoDifference(draft.suggestion, CaptureDraft.Suggestion(field: .output, text: "рыба"))
    }

    @Test
    func `consecutive translations in the same direction invalidate the configuration across idle`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let initial = try #require(draft.request)
        draft.finish(initial, translation: "привет")

        draft.edit("пока", in: .output)
        let firstToken = try #require(draft.typingID)
        draft.typingPaused(id: firstToken)
        let firstReverse = try #require(draft.request)
        draft.finish(firstReverse, translation: "bye")
        expectNoDifference(draft.suggestion, CaptureDraft.Suggestion(field: .input, text: "bye"))

        // Clearing the bottom text and retyping must produce a new configuration value so SwiftUI re-runs translationTask.
        draft.edit("", in: .output)
        #expect(draft.suggestion == nil)
        draft.edit("ты че то путаешь", in: .output)
        let secondToken = try #require(draft.typingID)
        draft.typingPaused(id: secondToken)
        let secondReverse = try #require(draft.request)
        #expect(secondReverse.configuration != firstReverse.configuration)
    }

    @Test
    func `redundant suggestion matching custom text stays hidden`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("dog", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.finish(first, translation: "собака")

        // Editing to a synonym whose back-translation matches the top word keeps the chip hidden.
        draft.edit("пёс", in: .output)
        let token = try #require(draft.typingID)
        draft.typingPaused(id: token)
        let request = try #require(draft.request)
        draft.finish(request, translation: "Dog")
        #expect(draft.suggestion == nil)
        expectNoDifference(draft.term, "dog")
        expectNoDifference(draft.translation, "пёс")
    }

    @Test
    func `typing a custom translation while translating replaces fill with a non-blocking suggestion`() throws {
        var draft = CaptureDraft(learnedLanguage: self.english, translationLanguage: self.russian)
        draft.edit("hello", in: .input, automatic: false)
        let first = try #require(draft.request)
        draft.edit("привет", in: .output)
        #expect(draft.canAdd)
        expectNoDifference(draft.primaryAction, .add(enabled: true))

        // Late completion from the cancelled first fill request is dropped.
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
}
