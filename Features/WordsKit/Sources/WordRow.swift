import ComponentKit
import SwiftUI
import WordModelKit

/// A saved word: its stage as a glyph, then the word over its translation under a spoiler. A tap reveals this one
/// translation, and a second tap hides it again.
struct WordRow: View {

    let word: Word

    let isTranslationHidden: Bool

    let onToggleReveal: (() -> Void)?

    var body: some View {
        if let onToggleReveal {
            Button(action: onToggleReveal) { self.label }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityHint(self.isTranslationHidden
                    ? WordsKitStrings.Words.Row.revealHint
                    : WordsKitStrings.Words.Row.hideHint)
        } else {
            self.label.accessibilityElement(children: .combine)
        }
    }

    private var label: some View {
        HStack(spacing: 14) {
            StageIcon(stage: self.word.stage, progress: self.word.memory.mastery)

            VStack(alignment: .leading, spacing: 2) {
                Text(self.word.term)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(self.word.translation)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .spoiler(isOn: self.isTranslationHidden)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .contentShape(.rect)
    }
}
