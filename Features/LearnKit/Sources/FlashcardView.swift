import ComponentKit
import SwiftUI
import WordModelKit

/// A word on the front, its translation on the back. Tap to flip; while dragging it tints toward the answer.
struct FlashcardView: View {

    let word: Word

    let dragProgress: CGFloat

    let dragDirection: CardSwipeView<Word, FlashcardView>.CardSwipeDirection

    let onPronounce: () -> Void

    @State private var isFlipped = false

    var body: some View {
        ZStack {
            Side(
                text: self.word.term,
                caption: self.word.stage == .new ? LearnKitStrings.Learn.newWord : nil,
                onPronounce: self.onPronounce,
            )
            .opacity(self.isFlipped ? 0 : 1)

            Side(text: self.word.translation, caption: nil, onPronounce: nil)
                .rotation3DEffect(.degrees(180), axis: (0, 1, 0))
                .opacity(self.isFlipped ? 1 : 0)
        }
        .rotation3DEffect(.degrees(self.isFlipped ? 180 : 0), axis: (0, 1, 0), perspective: 0.8)
        .overlay {
            DragFeedback(progress: self.dragProgress, direction: self.dragDirection)
        }
        .contentShape(.rect(cornerRadius: 28))
        .onTapGesture {
            Haptics.selection()
            withAnimation(.bouncy(duration: 0.5)) {
                self.isFlipped.toggle()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(self.isFlipped ? self.word.translation : self.word.term)
        .accessibilityHint(LearnKitStrings.Learn.cardHint)
        .accessibilityAction(named: LearnKitStrings.Learn.flip) {
            self.isFlipped.toggle()
        }
    }

    private struct Side: View {

        let text: String

        let caption: String?

        let onPronounce: (() -> Void)?

        var body: some View {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .strokeBorder(.separator.opacity(0.5), lineWidth: 1)
                .overlay {
                    Text(self.text)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.3)
                        .padding(24)
                }
                .overlay(alignment: .top) {
                    if let caption = self.caption {
                        Text(caption)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.blue.opacity(0.15), in: .capsule)
                            .foregroundStyle(.blue)
                            .padding(.top, 20)
                    }
                }
                .overlay(alignment: .bottom) {
                    if let onPronounce = self.onPronounce {
                        Button(LearnKitStrings.Learn.pronounce, systemImage: "speaker.wave.2.fill", action: onPronounce)
                            .labelStyle(.iconOnly)
                            .font(.title3.weight(.semibold))
                            .frame(width: 56, height: 56)
                            .padding(.bottom, 16)
                    }
                }
        }

    }

}

private struct DragFeedback: View {

    let progress: CGFloat

    let direction: CardSwipeView<Word, FlashcardView>.CardSwipeDirection

    var body: some View {
        let grade: Grade? =
            switch self.direction {
            case .right:
                .remembered
            case .left:
                .forgot
            case .idle:
                nil
            }
        if let grade, self.progress > 0 {
            RoundedRectangle(cornerRadius: 28)
                .fill(grade.color.opacity(0.15 * self.progress))
                .strokeBorder(grade.color.opacity(self.progress), lineWidth: 3)
                .overlay(alignment: grade == .remembered ? .topLeading : .topTrailing) {
                    Text(grade.title)
                        .font(.headline)
                        .foregroundStyle(grade.color)
                        .padding(20)
                }
                .opacity(self.progress)
                .allowsHitTesting(false)
        }
    }

}
