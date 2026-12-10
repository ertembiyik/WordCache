#if os(macOS)
import ComponentKit
import SwiftUI

/// The Mac's answers under the card, for a mouse and the keyboard: Space turns the card, the arrow keys answer the way
/// the swipe would, left for still learning and right for know.
struct PracticeControls: View {

    let onCommand: (CardSwipeCommand.Action) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                self.onCommand(.swipe(.left))
            } label: {
                Label(ComponentKitStrings.Flashcard.stillLearning, systemImage: "arrow.left")
            }
            .keyboardShortcut(.leftArrow, modifiers: [])
            .tint(.orange)

            Button(ComponentKitStrings.Flashcard.flip) {
                self.onCommand(.tap)
            }
            .keyboardShortcut(.space, modifiers: [])

            Button {
                self.onCommand(.swipe(.right))
            } label: {
                Label(ComponentKitStrings.Flashcard.know, systemImage: "arrow.right")
                    .labelStyle(.trailingIcon)
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .tint(.green)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        // The arrows are physical, like the swipe: right to left must not swap them.
        .environment(\.layoutDirection, .leftToRight)
    }

}

private struct TrailingIconLabelStyle: LabelStyle {

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }

}

extension LabelStyle where Self == TrailingIconLabelStyle {

    fileprivate static var trailingIcon: TrailingIconLabelStyle {
        TrailingIconLabelStyle()
    }

}
#endif
