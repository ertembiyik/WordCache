import ComponentKit
import SwiftUI
import WordModelKit

/// A word on the front and its translation on the back; a tap flips it.
struct CardContentView: View {

    let word: Word

    /// How far the card is dragged toward an answer, 0...1, and which way.
    let dragProgress: CGFloat

    let dragDirection: CardSwipeView<Word, CardContentView>.CardSwipeDirection

    /// Owned by the screen: the stack's gesture reports taps, so the card has no gesture of its own.
    let isFlipped: Bool

    let onFlip: () -> Void

    var body: some View {
        FlipView(angle: self.isFlipped ? 180 : 0, front: self.word.term, back: self.word.translation)
            .animation(.bouncy(duration: 0.6), value: self.isFlipped)
            .overlay {
                SwipeLabel(progress: self.dragProgress, direction: self.dragDirection)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(self.isFlipped ? self.word.translation : self.word.term)
            .accessibilityHint(LearnKitStrings.Learn.cardHint)
            .accessibilityAction(named: LearnKitStrings.Learn.flip, self.onFlip)
    }

}

/// The two faces turned by `angle`; SwiftUI interpolates the angle, so each frame shows whichever face is towards the viewer.
private struct FlipView: View, Animatable {

    var angle: Double

    let front: String

    let back: String

    var animatableData: Double {
        get { self.angle }
        set { self.angle = newValue }
    }

    var body: some View {
        let isFrontVisible = self.angle < 90
        ZStack {
            CardSideView(text: self.front)
                .opacity(isFrontVisible ? 1 : 0)

            CardSideView(text: self.back)
                .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                .opacity(isFrontVisible ? 0 : 1)
        }
        .rotation3DEffect(.degrees(self.angle), axis: (0, 1, 0), perspective: 0.8)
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
