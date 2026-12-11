import ComponentKit
import FactoryKit
import LearningKit
import SpeechKit
import SwiftUI
import WordModelKit

/// A word in the list with what can be done to it: a tap reveals its translation, the context menu pronounces it,
/// a swipe archives or deletes it. A Mac has the swipe's actions in the context menu too, for a mouse.
struct WordListRow: View {

    let word: Word

    let isTranslationHidden: Bool

    let onToggleReveal: () -> Void

    @Binding var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.pronouncer) private var pronouncer

    var body: some View {
        WordRow(word: self.word, isTranslationHidden: self.isTranslationHidden) {
            Haptics.selection()
            self.onToggleReveal()
        }
        .contextMenu {
            Button(WordsKitStrings.Words.pronounce, systemImage: "speaker.wave.2") {
                self.pronouncer.speak(self.word.term, language: self.word.sourceLanguage)
            }
            #if os(macOS)
            Divider()
            self.archiveButton
            self.deleteButton
            #endif
        }
        .swipeActions(edge: .trailing) {
            self.deleteButton
            self.archiveButton
                .tint(.indigo)
        }
        .plainRow()
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            self.perform { try self.vocabulary.delete([self.word.id]) }
        } label: {
            Label(WordsKitStrings.Words.delete, systemImage: "trash")
        }
    }

    private var archiveButton: some View {
        Button {
            self.perform { try self.vocabulary.setArchived(true, ids: [self.word.id]) }
        } label: {
            Label(WordsKitStrings.Words.archive, systemImage: "archivebox")
        }
    }

    private func perform(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            self.error = error
            Haptics.error()
        }
    }

}

extension View {

    /// A row of the plain list: page margins, no system separator, a dashed hairline underneath.
    func plainRow(hasDivider: Bool = true) -> some View {
        self
            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
            .listRowSeparator(.hidden)
            .overlay(alignment: .bottom) {
                if hasDivider {
                    DashedDivider()
                }
            }
    }

}
