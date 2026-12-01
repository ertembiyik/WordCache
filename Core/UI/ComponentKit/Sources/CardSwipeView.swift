public import SwiftUI

/// A stack of cards swiped right or left. Each swiped card flies out on its own, so fast swipes don't cut each other short.
public struct CardSwipeView<Item: Identifiable & Hashable, Content: View>: View {

    public enum CardSwipeDirection: Sendable {
        case left
        case right
        case idle

        init(offset: CGFloat) {
            if offset > 0 {
                self = .right
            } else if offset < 0 {
                self = .left
            } else {
                self = .idle
            }
        }
    }

    private struct FlyingCard: Identifiable {
        let item: Item
        let start: CGPoint
        let direction: CardSwipeDirection

        var id: Item.ID {
            self.item.id
        }
    }

    private let items: [Item]

    private let content: (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content

    private var triggerThreshold: CGFloat = 100

    private var visibleCount = 4

    private var onSwipeEnd: ((Item, CardSwipeDirection) -> Void)?

    private var onThresholdPassed: (() -> Void)?

    private var onNoMoreCardsLeft: (() -> Void)?

    @State private var remaining: [Item]

    @State private var flying = [FlyingCard]()

    @State private var offset = CGPoint.zero

    @State private var thresholdPassed = false

    @State private var width: CGFloat = 0

    public init(items: [Item],
                @ViewBuilder content: @escaping (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content) {
        self.items = items
        self.content = content
        self._remaining = State(initialValue: items)
    }

    public var body: some View {
        ZStack {
            ForEach(Array(self.remaining.prefix(self.visibleCount).enumerated()), id: \.element.id) { index, item in
                let isTop = index == 0
                self.content(
                    item,
                    isTop ? min(abs(self.offset.x) / self.triggerThreshold, 1) : 0,
                    isTop ? CardSwipeDirection(offset: self.offset.x) : .idle,
                )
                .allowsHitTesting(isTop)
                .modifier(CardSwipeEffect(index: index, offset: self.offset, triggerThreshold: self.triggerThreshold))
            }

            ForEach(self.flying) { card in
                FlyingCardView(start: card.start, endX: self.flightDistance(card.direction)) {
                    self.content(card.item, 1, card.direction)
                } onLanded: {
                    self.land(card)
                }
                .zIndex(5)
                .allowsHitTesting(false)
            }
        }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    self.drag(to: value.translation)
                }
                .onEnded { value in
                    self.endDrag(translation: value.translation, predicted: value.predictedEndTranslation)
                }
        )
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            self.width = width
        }
        .onChange(of: self.items) { _, items in
            self.remaining = items
            self.flying = []
            self.offset = .zero
        }
    }

    // MARK: Dragging

    private func drag(to translation: CGSize) {
        self.offset = CGPoint(x: translation.width, y: translation.height)
        let passed = abs(translation.width) >= self.triggerThreshold
        if passed != self.thresholdPassed {
            self.thresholdPassed = passed
            if passed {
                self.onThresholdPassed?()
            }
        }
    }

    /// A flick counts even short of the threshold: the predicted end, where the card would coast to, decides.
    private func endDrag(translation: CGSize, predicted: CGSize) {
        self.thresholdPassed = false
        let decisive = abs(translation.width) >= self.triggerThreshold ? translation.width : predicted.width
        guard abs(decisive) >= self.triggerThreshold * 1.5 || abs(translation.width) >= self.triggerThreshold,
              let item = self.remaining.first else {
            withAnimation(.spring(duration: 0.35, bounce: 0.25)) {
                self.offset = .zero
            }
            return
        }

        let direction = CardSwipeDirection(offset: decisive)
        self.flying.append(FlyingCard(item: item, start: self.offset, direction: direction))
        withAnimation(.spring(duration: 0.35, bounce: 0)) {
            self.remaining.removeFirst()
            self.offset = .zero
        }
        self.onSwipeEnd?(item, direction)
    }

    private func flightDistance(_ direction: CardSwipeDirection) -> CGFloat {
        let distance = max(self.width, 400) * 1.5
        return direction == .left ? -distance : distance
    }

    private func land(_ card: FlyingCard) {
        self.flying.removeAll { $0.id == card.id }
        if self.remaining.isEmpty, self.flying.isEmpty {
            self.onNoMoreCardsLeft?()
        }
    }

}

/// A swiped card coasting off screen from where the finger let go.
private struct FlyingCardView<Content: View>: View {

    let start: CGPoint

    let endX: CGFloat

    @ViewBuilder let content: () -> Content

    let onLanded: () -> Void

    @State private var position: CGPoint?

    var body: some View {
        let position = self.position ?? self.start
        self.content()
            .offset(x: position.x, y: position.y)
            .rotationEffect(.degrees(Double(position.x) / 20), anchor: .bottom)
            .onAppear {
                self.position = self.start
                withAnimation(.spring(duration: 0.4, bounce: 0)) {
                    self.position = CGPoint(x: self.endX, y: self.start.y + 40)
                } completion: {
                    self.onLanded()
                }
            }
    }

}

extension CardSwipeView {

    public func onSwipeEnd(_ action: @escaping (Item, CardSwipeDirection) -> Void) -> CardSwipeView {
        var copy = self
        copy.onSwipeEnd = action
        return copy
    }

    public func onNoMoreCardsLeft(_ action: @escaping () -> Void) -> CardSwipeView {
        var copy = self
        copy.onNoMoreCardsLeft = action
        return copy
    }

    public func onThresholdPassed(_ action: @escaping () -> Void) -> CardSwipeView {
        var copy = self
        copy.onThresholdPassed = action
        return copy
    }

}
