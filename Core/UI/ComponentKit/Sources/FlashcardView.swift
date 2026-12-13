public import SwiftUI
public import WordModelKit

/// A word on the front and its translation on the back, for `CardSwipeView`; a tap flips it.
public struct FlashcardView: View {

    private let front: String

    private let back: String

    private let example: WordExample?

    /// How far the card is dragged toward an answer, 0...1, and which way.
    private let dragProgress: CGFloat

    private let dragDirection: CardSwipeDirection

    /// Owned by the screen: the stack's gesture reports taps, so the card has no gesture of its own.
    private let isFlipped: Bool

    private let onFlip: () -> Void

    public init(front: String,
                back: String,
                example: WordExample? = nil,
                dragProgress: CGFloat,
                dragDirection: CardSwipeDirection,
                isFlipped: Bool,
                onFlip: @escaping () -> Void) {
        self.front = front
        self.back = back
        self.example = example
        self.dragProgress = dragProgress
        self.dragDirection = dragDirection
        self.isFlipped = isFlipped
        self.onFlip = onFlip
    }

    private var spokenBack: String {
        guard let sentence = self.example?.sentence else {
            return self.back
        }
        return [self.back, sentence, self.example?.translation, ComponentKitStrings.Flashcard.generated]
            .compactMap { $0 }.joined(separator: "\n")
    }

    public var body: some View {
        FlipView(angle: self.isFlipped ? 180 : 0, front: self.front, back: self.back, example: self.example)
            .animation(.bouncy(duration: 0.6), value: self.isFlipped)
            .overlay {
                SwipeLabel(progress: self.dragProgress, direction: self.dragDirection)
            }
            .padding(20)
            .readableWidth()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(self.isFlipped ? self.spokenBack : self.front)
            .accessibilityHint(ComponentKitStrings.Flashcard.hint)
            .accessibilityAction(named: ComponentKitStrings.Flashcard.flip, self.onFlip)
    }

}

/// The two faces turned by `angle`; SwiftUI interpolates the angle, so each frame shows whichever face is towards the viewer.
private struct FlipView: View, Animatable {

    var angle: Double

    let front: String

    let back: String
    let example: WordExample?

    var animatableData: Double {
        get { self.angle }
        set { self.angle = newValue }
    }

    var body: some View {
        let isFrontVisible = self.angle < 90
        ZStack {
            CardSideView(text: self.front, example: nil)
                .opacity(isFrontVisible ? 1 : 0)

            CardSideView(text: self.back, example: self.example)
                .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                .opacity(isFrontVisible ? 0 : 1)
        }
        .rotation3DEffect(.degrees(self.angle), axis: (0, 1, 0), perspective: 0.8)
    }

}

private struct CardSideView: View {

    let text: String
    let example: WordExample?

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color.secondarySystemGroupedBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(.separator.opacity(0.5), lineWidth: 2)
            )
            .overlay {
                let title = Text(self.text)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.01)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                if let example, let sentence = example.sentence {
                    VStack(spacing: 12) {
                        title
                        VStack(spacing: 5) {
                            Text(verbatim: sentence)
                            if let translation = example.translation {
                                Text(verbatim: translation)
                            }
                            Text(ComponentKitStrings.Flashcard.generated)
                                .font(.caption)
                        }
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                    }
                    .padding(16)
                } else {
                    title
                }
            }
    }

}

/// "Know" or "Still Learning" in the card's top corner, fading in with the drag.
private struct SwipeLabel: View {

    let progress: CGFloat

    let direction: CardSwipeDirection

    var body: some View {
        let style: (text: String, color: Color, alignment: Alignment, angle: Double)? =
            switch self.direction {
            case .right:
                (ComponentKitStrings.Flashcard.know, .green, .topLeading, -12)
            case .left:
                (ComponentKitStrings.Flashcard.stillLearning, .orange, .topTrailing, 12)
            case .idle:
                nil
            }
        if let style, self.progress > 0 {
            Text(style.text)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .textCase(.uppercase)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(style.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(style.color, lineWidth: 3))
                .rotationEffect(.degrees(style.angle))
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: style.alignment)
                // The swipe is physical, so the corners are too: right to left must not swap them.
                .environment(\.layoutDirection, .leftToRight)
                .opacity(Double(self.progress))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

}
