import ComponentKit
import SwiftUI
import WordModelKit

/// A word on the front and its translation on the back; a tap flips it.
struct CardContentView: View {

    let word: Word

    /// How far the card is dragged toward an answer, 0...1, and which way.
    let dragProgress: CGFloat

    let dragDirection: CardSwipeView<Word, CardContentView>.CardSwipeDirection

    @State private var progress = 0.0

    @State private var isFlipped = false

    var body: some View {
        KeyframeAnimator(initialValue: self.progress, trigger: self.isFlipped) { progress in
            ZStack {
                let isFrontVisible = progress <= 0.5

                CardSideView(text: self.word.term)
                    .opacity(isFrontVisible ? 1 : 0)

                CardSideView(text: self.word.translation)
                    .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                    .opacity(isFrontVisible ? 0 : 1)
            }
            .rotation3DEffect(.degrees(progress * 180), axis: (0, 1, 0), perspective: 0.8)
            .overlay {
                SwipeLabel(progress: self.dragProgress, direction: self.dragDirection)
            }
            .onTapGesture {
                self.flip()
            }
        } keyframes: { value in
            SpringKeyframe(abs(value - 1), duration: 0.6, spring: .bouncy)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(self.isFlipped ? self.word.translation : self.word.term)
        .accessibilityHint(LearnKitStrings.Learn.cardHint)
        .accessibilityAction(named: LearnKitStrings.Learn.flip) {
            self.flip()
        }
    }

    private func flip() {
        Haptics.selection()
        self.progress = self.isFlipped ? 1 : 0
        self.isFlipped.toggle()
    }

}

private struct CardSideView: View {

    let text: String

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
            .containerRelativeFrame([.horizontal, .vertical], alignment: .center) { length, _ in
                length - 20 * 2
            }
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(.separator.opacity(0.5), lineWidth: 2)
            )
            .overlay {
                Text(self.text)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.01)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }
    }

}

/// "Know" or "Still Learning" in the card's top corner, fading in with the drag.
private struct SwipeLabel: View {

    let progress: CGFloat

    let direction: CardSwipeView<Word, CardContentView>.CardSwipeDirection

    var body: some View {
        let style: (text: String, color: Color, alignment: Alignment, angle: Double)? =
            switch self.direction {
            case .right:
                (LearnKitStrings.Learn.know, .green, .topLeading, -12)
            case .left:
                (LearnKitStrings.Learn.stillLearning, .orange, .topTrailing, 12)
            case .idle:
                nil
            }
        if let style, self.progress > 0 {
            Text(style.text)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .textCase(.uppercase)
                .foregroundStyle(style.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(style.color, lineWidth: 3))
                .rotationEffect(.degrees(style.angle))
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style.alignment)
                .opacity(Double(self.progress))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

}
