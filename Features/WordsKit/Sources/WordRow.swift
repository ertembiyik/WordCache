import ComponentKit
import SwiftUI
import WordModelKit

/// A saved word with its translation under a spoiler; a tap reveals this one translation, and a second tap hides it again.
struct WordRow: View {

    let word: Word

    let isTranslationHidden: Bool

    let onToggleReveal: () -> Void

    var body: some View {
        Button(action: self.onToggleReveal) {
            HStack(spacing: 12) {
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

                Spacer(minLength: 12)

                ProgressRingView(progress: self.word.memory.mastery)
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(self.isTranslationHidden ? WordsKitStrings.Words.Row.revealHint : WordsKitStrings.Words.Row.hideHint)
    }

}
