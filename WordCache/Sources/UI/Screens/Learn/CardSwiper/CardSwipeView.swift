import SwiftUI

public struct CardSwipeView<Item: Identifiable & Hashable, Content: View>: View {

    enum CardSwipeDirection {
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

    final class Configuration {
        var triggerThreshold: CGFloat = 100
        var minimumDistance: CGFloat = 0
        var animateOnYAxes: Bool = true
        var onSwipeEnd: ((Item, CardSwipeDirection) -> Void)?
        var onThresholdPassed: (() -> Void)?
        var onNoMoreCardsLeft: (() -> Void)?
        var visibleCount = 4
        var screenWidth: CGFloat = 0
    }

    @State private var configuration = Configuration()
    @State private var poppedItem: Item?
    @State private var poppedOffset: CGPoint = .zero
    @State private var poppedDirection: CardSwipeDirection = .idle
    @State private var lastDirection: CardSwipeDirection = .idle
    @State private var offset: CGPoint = .zero
    @State private var thresholdPassed = false

    private let items: [Item]

    @State private var workingItems: [Item]
    @Binding private var selectedItem: Item?
    @Binding private var popTrigger: CardSwipeDirection?
    private let content: (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content

    private var visibleItems: [Item] {
        Array(self.workingItems.prefix(self.configuration.visibleCount))
    }

    init(
        items: [Item],
        selectedItem: Binding<Item?> = .constant(nil),
        popTrigger: Binding<CardSwipeDirection?> = .constant(nil),
        @ViewBuilder content: @escaping (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content
    ) {
        self.items = items
        self._workingItems = State(initialValue: items)
        self._selectedItem = selectedItem
        self._popTrigger = popTrigger
        self.content = content
    }
    
    public var body: some View {
        ZStack {
            ForEach(Array(zip(self.visibleItems.indices, self.visibleItems)), id: \.1.id) { index, item in
                let progress = index == 0 ? min(abs(self.offset.x) / self.configuration.triggerThreshold, 1) : 0

                self.content(item, progress, self.lastDirection)
                    .allowsHitTesting(index == 0)
                    .modifier(
                        CardSwipeEffect(
                            index: index,
                            offset: self.offset,
                            triggerThreshold: self.configuration.triggerThreshold
                        )
                    )
            }
        }
        .overlay {
            if let poppedItem {
                self.content(
                    poppedItem,
                    min(abs(self.poppedOffset.x) / self.configuration.triggerThreshold, 1),
                    self.poppedDirection
                )
                .modifier(
                    CardSwipeEffect(
                        index: 0,
                        offset: poppedOffset,
                        triggerThreshold: configuration.triggerThreshold
                    )
                )
                .id(poppedItem.id)
                .onAppear {
                    self.animatePoppedItem()
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: self.configuration.minimumDistance)
                .onChanged { value in
                    self.onDragChanged(value)
                }
                .onEnded { value in
                    if abs(value.translation.width) < self.configuration.triggerThreshold {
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
            self.configuration.screenWidth = size.width
        }
        .onChange(of: self.popTrigger ?? .idle) { _, newValue in
            guard newValue != .idle else {
                return
            }

            self.lastDirection = newValue
            self.popItem(notifyCaller: false)
            self.popTrigger = nil
        }
    }
    
    private func onDragChanged(_ value: DragGesture.Value) {
        let translation = value.translation.width
        let correction = self.correction(for: translation)
        let offsetX = translation + correction
        let offsetY = self.configuration.animateOnYAxes
            ? value.translation.height
            : 0
        self.offset = CGPoint(x: offsetX, y: offsetY)
        
        let newDirection = CardSwipeDirection(offset: offsetX)
        if self.lastDirection != newDirection {
            self.lastDirection = newDirection
        }
        
        let thresholdReached = abs(offsetX) >= self.configuration.triggerThreshold
        if thresholdReached != self.thresholdPassed {
            self.thresholdPassed = thresholdReached
            if thresholdReached {
                self.configuration.onThresholdPassed?()
            }
        }
    }

    private func correction(for translation: CGFloat) -> CGFloat {
        if translation >= self.configuration.minimumDistance {
            -self.configuration.minimumDistance
        } else if translation <= -self.configuration.minimumDistance {
            self.configuration.minimumDistance
        } else {
            -translation
        }
    }
    
    private func animatePoppedItem() {
        let multiplier: CGFloat = self.poppedDirection == .left ? -1 : 1
        
        withAnimation(.spring(duration: 0.5)) {
            self.poppedOffset.x += (self.configuration.screenWidth * multiplier)
        } completion: {
            self.poppedItem = nil
            self.poppedOffset = .zero

            if self.workingItems.isEmpty {
                self.configuration.onNoMoreCardsLeft?()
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
            self.configuration.onSwipeEnd?(poppedItem, self.lastDirection)
        }
        self.offset = .zero
    }
}

extension CardSwipeView {
    func configure(
        threshold: CGFloat,
        minimumDistance: CGFloat,
        animateOnYAxes: Bool
    ) -> CardSwipeView {
        self.configuration.triggerThreshold = threshold
        self.configuration.minimumDistance = minimumDistance
        self.configuration.animateOnYAxes = animateOnYAxes
        return self
    }
    
    func onSwipeEnd(_ newValue: @escaping (Item, CardSwipeDirection) -> Void) -> CardSwipeView {
        self.configuration.onSwipeEnd = newValue
        return self
    }
    
    func onNoMoreCardsLeft(_ newValue: @escaping () -> Void) -> CardSwipeView {
        self.configuration.onNoMoreCardsLeft = newValue
        return self
    }
    
    func onThresholdPassed(_ newValue: @escaping () -> Void) -> CardSwipeView {
        self.configuration.onThresholdPassed = newValue
        return self
    }
    
}
