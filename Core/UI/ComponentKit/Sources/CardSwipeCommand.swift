public import Foundation

/// An answer given without touching the card, by a key or a button: `CardSwipeView.commanded(by:)` acts on each new one.
public struct CardSwipeCommand: Equatable, Sendable {

    public enum Action: Equatable, Sendable {
        case tap
        case swipe(CardSwipeDirection)
    }

    public let action: Action

    /// Tells two commands with the same action apart.
    private let id = UUID()

    public init(_ action: Action) {
        self.action = action
    }

}
