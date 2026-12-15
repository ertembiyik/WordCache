import ComponentKit
import FactoryKit
import SpeechKit
import SwiftUI
import WordModelKit

struct WordListRow<PackMenu: View>: View {
    let word: Word
    let selecting: Bool
    let isTranslationHidden: Bool
    let onToggleReveal: () -> Void
    let onSelect: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void
    @ViewBuilder let packMenu: () -> PackMenu

    @Injected(\Container.pronouncer) private var pronouncer

    var body: some View {
        self.row
            .contextMenu {
                if !self.selecting {
                    Button(WordsKitStrings.Words.select, systemImage: "checkmark.circle", action: self.onSelect)
                    if !self.word.isArchived {
                        Button(WordsKitStrings.Words.pronounce, systemImage: "speaker.wave.2") {
                            self.pronouncer.speak(self.word.term, language: self.word.sourceLanguage)
                        }
                        self.packMenu()
                    }
                    Divider()
                    self.archiveButton
                    self.deleteButton
                }
            }
            .swipeActions(allowsFullSwipe: !self.word.isArchived) {
                if !self.selecting {
                    self.deleteButton
                    self.archiveButton.tint(self.word.isArchived ? .blue : .indigo)
                }
            }
    }

    @ViewBuilder
    private var row: some View {
        if self.word.isArchived {
            VStack(alignment: .leading, spacing: 2) {
                Text(self.word.term)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                Text(self.word.translation)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        } else {
            WordRow(
                word: self.word,
                isTranslationHidden: self.isTranslationHidden,
                onToggleReveal: self.selecting
                    ? nil
                    : {
                        Haptics.selection()
                        self.onToggleReveal()
                    },
            )
            .plainRow()
        }
    }

    private var deleteButton: some View {
        Button(WordsKitStrings.Words.delete, systemImage: "trash", role: .destructive, action: self.onDelete)
    }

    private var archiveButton: some View {
        Button(
            self.word.isArchived ? WordsKitStrings.Words.restore : WordsKitStrings.Words.archive,
            systemImage: self.word.isArchived ? "arrow.uturn.backward" : "archivebox",
            action: self.onArchive,
        )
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
