public import SwiftUI

public struct CardSwipeView<Item: Identifiable & Hashable, Content: View>: View {

    public enum CardSwipeDirection: Sendable {
        case left
        case right
        case idle

        init(offset: CGFloat) {
            if offset > 0 {
                self = .right
            } else if offset == 0 {
                self = .idle
            } else {
                self = .left
            }
        }
    }

    private var triggerThreshold: CGFloat = 100

    private var minimumDistance: CGFloat = 0

    private var animatesOnYAxis = true

    private var visibleCount = 4

    private var onSwipeEnd: ((Item, CardSwipeDirection) -> Void)?

    private var onThresholdPassed: (() -> Void)?

    private var onNoMoreCardsLeft: (() -> Void)?

    @State private var screenWidth: CGFloat = 0

    @State private var poppedItem: Item?
    @State private var poppedOffset = CGPoint.zero
    @State private var poppedDirection = CardSwipeDirection.idle
    @State private var lastDirection = CardSwipeDirection.idle
    @State private var offset = CGPoint.zero
    @State private var thresholdPassed = false

    private let items: [Item]

    @State private var workingItems: [Item]
    @Binding private var selectedItem: Item?
    @Binding private var popTrigger: CardSwipeDirection?
    private let content: (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content

    private var visibleItems: [Item] {
        Array(self.workingItems.prefix(self.visibleCount))
    }

    public init(items: [Item],
                selectedItem: Binding<Item?> = .constant(nil),
                popTrigger: Binding<CardSwipeDirection?> = .constant(nil),
                @ViewBuilder content: @escaping (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content) {
        self.items = items
        self._workingItems = State(initialValue: items)
        self._selectedItem = selectedItem
        self._popTrigger = popTrigger
        self.content = content
    }

    public var body: some View {
        ZStack {
            ForEach(Array(zip(self.visibleItems.indices, self.visibleItems)), id: \.1.id) { index, item in
                let progress = index == 0 ? min(abs(self.offset.x) / self.triggerThreshold, 1) : 0

                self.content(item, progress, self.lastDirection)
                    .allowsHitTesting(index == 0)
                    .modifier(
                        CardSwipeEffect(
                            index: index,
                            offset: self.offset,
                            triggerThreshold: self.triggerThreshold,
                        )
                    )
            }
        }
        .overlay {
            if let poppedItem {
                self.content(
                    poppedItem,
                    min(abs(self.poppedOffset.x) / self.triggerThreshold, 1),
                    self.poppedDirection,
                )
                .modifier(
                    CardSwipeEffect(
                        index: 0,
                        offset: self.poppedOffset,
                        triggerThreshold: self.triggerThreshold,
                    )
                )
                .id(poppedItem.id)
                .onAppear {
                    self.animatePoppedItem()
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: self.minimumDistance)
                .onChanged { value in
                    self.onDragChanged(value)
                }
                .onEnded { value in
                    if abs(value.translation.width) < self.triggerThreshold {
                        withAnimation(.bouncy) {
                            self.offset = .zero
                        }
                    } else if !self.workingItems.isEmpty {
                        self.popItem()
                    }
                }
        )
        .onAppear {
            self.selectedItem = self.visibleItems.first
        }
        .onChange(of: self.items) { _, newValue in
            self.workingItems = newValue
            self.selectedItem = newValue.first
        }
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            self.screenWidth = size.width
        }
        .onChange(of: self.popTrigger ?? .idle) { _, newValue in
            guard newValue != .idle else {
                return
            }

            self.lastDirection = newValue
            self.popItem()
            self.popTrigger = nil
        }
    }

    private func onDragChanged(_ value: DragGesture.Value) {
        let translation = value.translation.width
        let correction = self.correction(for: translation)
        let offsetX = translation + correction
        let offsetY = self.animatesOnYAxis
            ? value.translation.height
            : 0
        self.offset = CGPoint(x: offsetX, y: offsetY)

        let newDirection = CardSwipeDirection(offset: offsetX)
        if self.lastDirection != newDirection {
            self.lastDirection = newDirection
        }

        let thresholdReached = abs(offsetX) >= self.triggerThreshold
        if thresholdReached != self.thresholdPassed {
            self.thresholdPassed = thresholdReached
            if thresholdReached {
                self.onThresholdPassed?()
            }
        }
    }

    private func correction(for translation: CGFloat) -> CGFloat {
        if translation >= self.minimumDistance {
            -self.minimumDistance
        } else if translation <= -self.minimumDistance {
            self.minimumDistance
        } else {
            -translation
        }
    }

    private func animatePoppedItem() {
        let multiplier: CGFloat = self.poppedDirection == .left ? -1 : 1

        withAnimation(.spring(duration: 0.5)) {
            self.poppedOffset.x += (self.screenWidth * multiplier)
        } completion: {
            self.poppedItem = nil
            self.poppedOffset = .zero

            if self.workingItems.isEmpty {
                self.onNoMoreCardsLeft?()
            }
        }
    }

    private func popItem(notifyCaller: Bool = true) {
        guard !self.workingItems.isEmpty else {
            return
        }

        self.poppedOffset = self.offset
        self.poppedDirection = self.lastDirection
        self.poppedItem = self.workingItems.removeFirst()
        self.selectedItem = self.workingItems.first
        if let poppedItem, notifyCaller {
            self.onSwipeEnd?(poppedItem, self.lastDirection)
        }
        self.offset = .zero
    }
}

extension CardSwipeView {

    public func configure(threshold: CGFloat, minimumDistance: CGFloat, animatesOnYAxis: Bool) -> CardSwipeView {
        var copy = self
        copy.triggerThreshold = threshold
        copy.minimumDistance = minimumDistance
        copy.animatesOnYAxis = animatesOnYAxis
        return copy
    }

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
