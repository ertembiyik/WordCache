import SwiftUI
import WordModelKit

/// A card fills the screen and turns on a tap; once turned, two buttons answer it. Double Tap does the usual next thing:
/// turns the card, then answers "know".
struct WatchCardView: View {

    let card: WatchLearnModel.Card

    let isRevealed: Bool

    let onFlip: () -> Void

    let onGrade: (Grade) -> Void

    var body: some View {
        VStack(spacing: 6) {
            Button(action: self.onFlip) {
                VStack(spacing: 4) {
                    if self.isRevealed {
                        Text(self.card.front)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Text(self.isRevealed ? self.card.back : self.card.front)
                        .font(.title2.weight(.bold))
                        .lineLimit(4)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.opacity)
                    if !self.isRevealed {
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
            .handGestureShortcut(.primaryAction, isEnabled: !self.isRevealed)
            .accessibilityHint(self.isRevealed ? "" : WatchLearnKitStrings.Card.flip)

            if self.isRevealed {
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
                    .handGestureShortcut(.primaryAction)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 4)
        .containerBackground(self.card.word.stage.color.gradient.opacity(0.3), for: .navigation)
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
