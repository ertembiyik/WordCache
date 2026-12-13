import ComponentKit
import SwiftUI
import WordModelKit

/// The picked word as the Learn tab's card: tap to see the translation, swipe to answer.
struct PracticePage: View {

    let word: Word

    let onAnswer: (Grade) -> Void

    @State private var isFlipped = false

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Practice.title,
            subtitle: self.isFlipped
                ? OnboardingKitStrings.Onboarding.Practice.swipeHint
                : OnboardingKitStrings.Onboarding.Practice.flipHint,
            subtitleLines: 2,
            isContentFullWidth: true,
        ) {
            CardSwipeView(items: [self.word]) { word, progress, direction in
                FlashcardView(
                    front: word.term,
                    back: word.translation,
                    tint: CardTint(id: word.id),
                    dragProgress: progress,
                    dragDirection: direction,
                    isFlipped: self.isFlipped,
                ) {
                    self.flip()
                }
            }
            .onTap { _ in
                self.flip()
            }
            .onThresholdPassed {
                Haptics.selection()
            }
            .onSwipeEnd { _, direction in
                self.onAnswer(direction == .right ? .remembered : .forgot)
            }
            .padding(.top, 4)
        } footer: {
            EmptyView()
        }
        .animation(.smooth(duration: 0.25), value: self.isFlipped)
    }

    private func flip() {
        Haptics.selection()
        self.isFlipped.toggle()
    }

}
