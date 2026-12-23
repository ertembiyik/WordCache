import LearningKit
import SwiftUI
import WordModelKit

/// A card turns on a tap; the two buttons under it answer it at any time. Double Tap does the usual next thing: turns the
/// card, then answers "know".
struct WatchCardView: View {

    let card: PracticeModel.Card

    let isRevealed: Bool

    let isSelected: Bool

    let onFlip: () -> Void

    let onGrade: (Grade) -> Void

    var body: some View {
        VStack(spacing: 6) {
            Button(action: self.onFlip) {
                VStack(spacing: 4) {
                    if self.card.total > 1 {
                        Text(verbatim: "\(self.card.position)/\(self.card.total)")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    if self.isRevealed {
                        Text(self.card.front)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Text(self.isRevealed ? self.card.back : self.card.front)
                        .font(.title2.weight(.bold))
                        .lineLimit(3)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.opacity)
                    if self.isRevealed, let example = self.card.highlightedExample {
                        Text(example)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    } else if !self.isRevealed {
                        Text(WatchLearnKitStrings.Card.flip)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .handGestureShortcut(.primaryAction, isEnabled: self.isSelected && !self.isRevealed)
            .accessibilityHint(self.isRevealed ? "" : WatchLearnKitStrings.Card.flip)

            HStack(spacing: 8) {
                self.answer(
                    .forgot,
                    title: WatchLearnKitStrings.Card.stillLearning,
                    symbol: "xmark",
                    color: Stage.learning.color,
                )
                self.answer(
                    .remembered,
                    title: WatchLearnKitStrings.Card.know,
                    symbol: "checkmark",
                    color: Stage.mastered.color,
                )
                .handGestureShortcut(.primaryAction, isEnabled: self.isSelected && self.isRevealed)
            }
        }
        .padding(.horizontal, 4)
        .animation(.snappy(duration: 0.2), value: self.isRevealed)
        .sensoryFeedback(.selection, trigger: self.isRevealed)
        .sensoryFeedback(.impact, trigger: self.card.word.id)
    }

    private func answer(_ grade: Grade, title: String, symbol: String, color: Color) -> some View {
        Button {
            self.onGrade(grade)
        } label: {
            Image(systemName: symbol)
                .font(.title3.weight(.bold))
                .frame(maxWidth: .infinity)
        }
        .tint(color)
        .accessibilityLabel(title)
    }

}
