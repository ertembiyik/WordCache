public import SwiftUI

/// A stack of cards swiped right or left. A card stays the same view from the moment it joins the visible stack until it
/// has flown off screen: the swipe only animates its geometry, so nothing is swapped, faded or redrawn mid-flight.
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

    private struct Geometry {
        var offset = CGSize.zero
        var rotation = Angle.zero
        var scale: CGFloat = 1
        var opacity: Double = 1
        var zIndex: Double = 0
    }

    private let items: [Item]

    private let content: (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content

    private let triggerThreshold: CGFloat = 100

    private let visibleCount = 4

    private var onSwipeEnd: ((Item, CardSwipeDirection) -> Void)?

    private var onThresholdPassed: (() -> Void)?

    private var onNoMoreCardsLeft: (() -> Void)?

    /// Cards on their way off screen, and which way.
    @State private var flying = [Item.ID: CardSwipeDirection]()

    /// Cards that have left the screen.
    @State private var gone = Set<Item.ID>()

    @State private var drag = CGSize.zero

    @State private var thresholdPassed = false

    @State private var width: CGFloat = 0

    public init(items: [Item],
                @ViewBuilder content: @escaping (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content) {
        self.items = items
        self.content = content
    }

    public var body: some View {
        let waiting = self.items.filter { self.flying[$0.id] == nil && !self.gone.contains($0.id) }
        let stacked = Array(waiting.prefix(self.visibleCount))
        let shown = self.items.filter { item in
            self.flying[item.id] != nil || stacked.contains { $0.id == item.id }
        }

        ZStack {
            ForEach(shown, id: \.id) { item in
                let stackIndex = stacked.firstIndex { $0.id == item.id }
                let flight = self.flying[item.id]
                let geometry = self.geometry(stackIndex: stackIndex, flight: flight)
                self.content(item, self.labelProgress(stackIndex: stackIndex, flight: flight), flight ?? (stackIndex == 0
                        ? CardSwipeDirection(offset: self.drag.width)
                        : .idle))
                    .scaleEffect(geometry.scale)
                    .offset(geometry.offset)
                    .rotationEffect(geometry.rotation, anchor: .bottom)
                    .opacity(geometry.opacity)
                    .zIndex(geometry.zIndex)
                    .allowsHitTesting(stackIndex == 0)
                    .transition(.identity)
            }
        }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    self.dragChanged(value.translation)
                }
                .onEnded { value in
                    self.dragEnded(translation: value.translation, predicted: value.predictedEndTranslation)
                }
        )
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            self.width = width
        }
        .onChange(of: self.items) {
            self.flying = [:]
            self.gone = []
            self.drag = .zero
        }
    }

    // MARK: Geometry

    /// One geometry for every state, so SwiftUI interpolates any change — lifting the stack, flying out — on the same modifiers.
    private func geometry(stackIndex: Int?, flight: CardSwipeDirection?) -> Geometry {
        if let flight {
            let distance = max(self.width, 400) * 1.5 * (flight == .left ? -1 : 1)
            return Geometry(offset: CGSize(width: distance, height: 40), rotation: .degrees(distance / 20), zIndex: 10)
        }

        guard let stackIndex else {
            return Geometry(opacity: 0)
        }

        let progress = min(abs(self.drag.width) / self.triggerThreshold, 1)
        switch stackIndex {
        case 0:
            return Geometry(offset: self.drag, rotation: .degrees(self.drag.width / 20), zIndex: 4)
        case 1:
            return Geometry(offset: CGSize(width: 0, height: (1 - progress) * 50), scale: 0.9 + progress * 0.1, zIndex: 3)
        case 2:
            return Geometry(offset: CGSize(width: 0, height: 110 - progress * 60), scale: 0.8 + progress * 0.1, zIndex: 2)
        default:
            return Geometry(
                offset: CGSize(width: 0, height: 180 - progress * 70),
                scale: 0.7 + progress * 0.1,
                opacity: progress,
                zIndex: 1,
            )
        }
    }

    private func labelProgress(stackIndex: Int?, flight: CardSwipeDirection?) -> CGFloat {
        if flight != nil {
            return 1
        }

        return stackIndex == 0 ? min(abs(self.drag.width) / self.triggerThreshold, 1) : 0
    }

    // MARK: Dragging

    private func dragChanged(_ translation: CGSize) {
        self.drag = translation
        let passed = abs(translation.width) >= self.triggerThreshold
        if passed != self.thresholdPassed {
            self.thresholdPassed = passed
            if passed {
                self.onThresholdPassed?()
            }
        }
    }

    /// A flick counts even short of the threshold: where the card would coast to decides.
    private func dragEnded(translation: CGSize, predicted: CGSize) {
        self.thresholdPassed = false
        let decisive = abs(translation.width) >= self.triggerThreshold ? translation.width : predicted.width
        // Read from state, not the last render: a fast second swipe can arrive before the stack redraws.
        let next = self.items.first { self.flying[$0.id] == nil && !self.gone.contains($0.id) }
        guard abs(decisive) >= self.triggerThreshold, let item = next else {
            withAnimation(.spring(duration: 0.35, bounce: 0.25)) {
                self.drag = .zero
            }
            return
        }

        let direction = CardSwipeDirection(offset: decisive)
        withAnimation(.spring(duration: 0.45, bounce: 0)) {
            self.flying[item.id] = direction
            self.drag = .zero
        } completion: {
            self.flying[item.id] = nil
            self.gone.insert(item.id)
            if self.flying.isEmpty, self.gone.count == self.items.count {
                self.onNoMoreCardsLeft?()
            }
        }
        self.onSwipeEnd?(item, direction)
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
