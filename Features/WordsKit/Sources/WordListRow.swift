import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SpeechKit
import SwiftUI
import WordModelKit

/// A word in the list with what can be done to it: a tap reveals its translation, the context menu pronounces it,
/// a swipe archives or deletes it. A Mac has the swipe's actions in the context menu too, for a mouse.
struct WordListRow: View {

    let word: Word
    let packs: [WordPack]
    @Binding var newPackWord: Word?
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
            self.packMenu
            Divider()
            self.archiveButton
            self.deleteButton
        }
        .swipeActions(edge: .trailing) {
            self.deleteButton
            self.archiveButton
                .tint(.indigo)
        }
        .plainRow()
    }

    private var packMenu: some View {
        let title = self.word.packID == nil ? WordsKitStrings.Words.addToPack : WordsKitStrings.Words.moveToPack
        let matches = self.packs.filter {
            Locale.Language(identifier: $0.learn).id == self.word.sourceLanguage.id &&
                Locale.Language(identifier: $0.speak).id == self.word.targetLanguage.id
        }
        return Menu(title, systemImage: "folder.badge.plus") {
            Button(WordsKitStrings.Packs.create, systemImage: "folder.badge.plus") {
                self.newPackWord = self.word
            }
            if !matches.isEmpty {
                Section(WordsKitStrings.Words.yourPacks) {
                    ForEach(matches) { pack in
                        Button { self.assign(pack.id) } label: {
                            PackMenuLabel(pack: pack)
                        }.disabled(pack.id == self.word.packID)
                    }
                }
            }
            if self.word.packID != nil {
                Divider()
                Button(WordsKitStrings.Words.removeFromPack, systemImage: "folder.badge.minus") {
                    self.assign(nil)
                }
            }
        }
    }

    private func assign(_ packID: UUID?) {
        Task {
            do {
                try await self.vocabulary.assign(self.word, to: packID)
                Haptics.selection()
                await Container.shared.reminders().reschedule()
            } catch {
                self.error = error
                Haptics.error()
            }
        }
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
