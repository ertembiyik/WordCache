public import SwiftUI

/// A sentence that uses the card's word, with its translation when there is one.
public struct FlashcardExample: Hashable, Sendable {

    public let text: AttributedString

    public let translation: String?

    public init(text: AttributedString, translation: String?) {
        self.text = text
        self.translation = translation?.isEmpty == true ? nil : translation
    }

}

/// A word on the front and its translation on the back, for `CardSwipeView`; a tap flips it. The back repeats the
/// front's word above the answer, and carries an example sentence when the word has one.
public struct FlashcardView: View {

    private let front: String

    private let back: String

    private let tint: CardTint

    private let example: FlashcardExample?

    /// How far the card is dragged toward an answer, 0...1, and which way.
    private let dragProgress: CGFloat

    private let dragDirection: CardSwipeDirection

    /// Owned by the screen: the stack's gesture reports taps, so the card has no gesture of its own.
    private let isFlipped: Bool

    @State private var showsTranslation = false

    private let onFlip: () -> Void

    public init(front: String,
                back: String,
                tint: CardTint,
                example: FlashcardExample? = nil,
                dragProgress: CGFloat,
                dragDirection: CardSwipeDirection,
                isFlipped: Bool,
                onFlip: @escaping () -> Void) {
        self.front = front
        self.back = back
        self.tint = tint
        self.example = example
        self.dragProgress = dragProgress
        self.dragDirection = dragDirection
        self.isFlipped = isFlipped
        self.onFlip = onFlip
    }

    private var spokenBack: String {
        guard let example = self.example else {
            return self.back
        }
        return [self.back, String(example.text.characters), self.showsTranslation ? example.translation : nil]
            .compactMap { $0 }.joined(separator: "\n")
    }

    public var body: some View {
        FlipView(
            angle: self.isFlipped ? 180 : 0,
            front: self.front,
            back: self.back,
            tint: self.tint,
            example: self.example,
            showsTranslation: self.$showsTranslation,
        )
        .onChange(of: self.isFlipped) {
            if !self.isFlipped {
                self.showsTranslation = false
            }
        }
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

    let tint: CardTint

    let example: FlashcardExample?
    @Binding var showsTranslation: Bool

    var animatableData: Double {
        get { self.angle }
        set { self.angle = newValue }
    }

    var body: some View {
        let isFrontVisible = self.angle < 90
        ZStack {
            CardSideView(tint: self.tint) {
                CardWord(text: self.front)
            }
            .opacity(isFrontVisible ? 1 : 0)

            CardSideView(tint: self.tint) {
                CardBackPage(
                    word: self.front,
                    answer: self.back,
                    example: self.example,
                    showsTranslation: self.$showsTranslation,
                )
            }
            .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
            .opacity(isFrontVisible ? 0 : 1)
            .transformPreference(CardButtonKey.self) { button in
                if isFrontVisible {
                    button = nil
                }
            }
        }
        .rotation3DEffect(.degrees(self.angle), axis: (0, 1, 0), perspective: 0.8)
    }

}

/// One face of the card: the word's soft colour, with the face's content on it.
private struct CardSideView<Content: View>: View {

    let tint: CardTint

    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(self.tint.fill(for: self.colorScheme))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(self.tint.bezel(for: self.colorScheme), lineWidth: 4)
            }
            .overlay {
                self.content
            }
    }

}

/// The front: the word alone, as large as fits.
private struct CardWord: View {

    let text: String

    var body: some View {
        Text(self.text)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.01)
            .font(.system(size: 44, weight: .bold, design: .rounded))
            .foregroundStyle(.primary)
            .padding(24)
    }

}

private struct CardBackPage: View {
    let word: String
    let answer: String
    let example: FlashcardExample?
    @Binding var showsTranslation: Bool

    var body: some View {
        VStack(spacing: 10) {
            Text(self.word)
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .foregroundStyle(.secondary)
                .minimumScaleFactor(0.6)
                .frame(maxHeight: .infinity, alignment: .bottom)

            Text(self.answer)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.5)
                .layoutPriority(1)

            VStack(spacing: 10) {
                if let example {
                    Spacer(minLength: 0)
                        .frame(maxHeight: 56)
                    Text(example.text)
                        .font(.system(.body, design: .rounded))
                        .layoutPriority(1)
                    if let translation = example.translation {
                        if self.showsTranslation {
                            Text(translation)
                                .font(.system(.callout, design: .rounded))
                                .foregroundStyle(.secondary)
                        } else {
                            let title = ComponentKitStrings.Flashcard.showTranslation
                            Label(title, systemImage: "translate")
                                .font(.system(.footnote, design: .rounded, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .frame(minHeight: 44)
                                .anchorPreference(key: CardButtonKey.self, value: .bounds) { anchor in
                                    CardButtonKey.Target(bounds: anchor, title: title) {
                                        self.showsTranslation = true
                                    }
                                }
                        }
                    }
                } else {
                    Spacer(minLength: 0)
                }
            }
            .minimumScaleFactor(0.65)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .multilineTextAlignment(.center)
        .padding(24)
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
