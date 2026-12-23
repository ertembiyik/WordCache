import FactoryKit
import SpeechKit
import SwiftUI
import WordModelKit

/// A word with its stage's colour. Its translation hides under speckles until a tap, as on iPhone.
struct WatchWordRow: View {

    let word: Word

    let isTranslationHidden: Bool

    let onToggleReveal: () -> Void

    @Injected(\Container.pronouncer) private var pronouncer

    var body: some View {
        HStack(spacing: 8) {
            Button(action: self.onToggleReveal) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(self.word.stage.color)
                        .frame(width: 8, height: 8)
                        .accessibilityLabel(self.word.stage.title)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(self.word.term)
                            .font(.headline)
                        Text(self.word.translation)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .opacity(self.isTranslationHidden ? 0 : 1)
                            .accessibilityHidden(self.isTranslationHidden)
                            .overlay {
                                if self.isTranslationHidden {
                                    WatchSpoiler()
                                        .transition(.opacity)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint(
                self.isTranslationHidden ? WatchLearnKitStrings.Words.Row.revealHint : WatchLearnKitStrings.Words.Row.hideHint
            )

            if !self.isTranslationHidden {
                Button {
                    self.pronouncer.speak(self.word.term, language: self.word.sourceLanguage)
                } label: {
                    Image(systemName: "speaker.wave.2")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(WatchLearnKitStrings.Words.pronounce)
            }
        }
        .animation(.default, value: self.isTranslationHidden)
    }

}
