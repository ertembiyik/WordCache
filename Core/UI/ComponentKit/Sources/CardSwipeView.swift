public import SwiftUI

/// A stack of cards swiped right or left. A card stays the same view from the moment it joins the visible stack until it
/// has flown off screen: the swipe only animates its geometry, so nothing is swapped, faded or redrawn mid-flight.
public struct CardSwipeView<Item: Identifiable & Hashable, Content: View>: View {

    /// A swiped card on its way out: which way, and where it ends up off screen.
    private struct Flight {
        let direction: CardSwipeDirection
        let end: CGSize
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

    private var onTap: ((Item) -> Void)?

    private var command: CardSwipeCommand?

    private var dealsIn = false

    /// False only while a stack that deals in waits below its place.
    @State private var isDealt = false

    /// Cards on their way off screen, and which way.
    @State private var flying = [Item.ID: Flight]()

    /// Cards that have left the screen.
    @State private var gone = Set<Item.ID>()

    /// The top card's drag, set in the frame the finger moves (`onCardDrag`).
    @State private var drag = CGSize.zero

    /// How far the drag has lifted the cards underneath, 0 to 1. Kept apart from `drag`, which lets go in a transaction
    /// of its own (`release`): a release clears this in the transaction that starts the flight (`fly`) or the return
    /// (`settle`), so the card underneath never sees a frame with one changed and not the other. That frame is a jump.
    @State private var lift: CGFloat = 0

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
                let direction = flight?.direction ?? (stackIndex == 0 ? CardSwipeDirection(offset: self.drag.width) : .idle)
                self.content(item, self.labelProgress(stackIndex: stackIndex, flight: flight), direction)
                    .scaleEffect(geometry.scale, anchor: .bottom)
                    .offset(geometry.offset)
                    .rotationEffect(geometry.rotation, anchor: .bottom)
                    .opacity(geometry.opacity)
                    .zIndex(geometry.zIndex)
                    .allowsHitTesting(stackIndex == 0)
                    .accessibilityHidden(stackIndex != 0)
                    .transformPreference(CardButtonKey.self) { button in
                        if stackIndex != 0 {
                            button = nil
                        }
                    }
                    .transition(.identity)
                    .animation(self.dealAnimation(stackIndex: stackIndex), value: self.isDealt)
            }
        }
        .contentShape(.rect)
        // One gesture from the first touch: a child tap gesture would make the drag wait until the tap fails.
        .onCardDrag { translation in
            self.drag = translation
            self.dragChanged(translation)
        } onEnded: { release in
            self.release()
            self.dragEnded(translation: release.translation, predicted: release.predicted, velocity: release.velocity)
        } onCancelled: {
            self.release()
            self.settle()
        }
        .overlayPreferenceValue(CardButtonKey.self) { target in
            if let target {
                GeometryReader { proxy in
                    let rect = proxy[target.bounds]
                    Button(action: target.perform) {
                        Color.clear
                            .frame(width: rect.width, height: rect.height)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(target.title)
                    .position(x: rect.midX, y: rect.midY)
                }
            }
        }
        .onAppear {
            self.isDealt = true
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            self.width = width
        }
        .onChange(of: self.command) { _, command in
            guard let command, let next = self.nextItem else {
                return
            }

            switch command.action {
            case .tap:
                self.onTap?(next)
            case .swipe(let direction):
                self.fly(next, direction: direction, from: .zero, velocity: .zero)
            }
        }
        .onChange(of: self.items) {
            // A card taken out of the stack mustn't bring the swiped ones back.
            let ids = Set(self.items.map(\.id))
            self.flying = self.flying.filter { ids.contains($0.key) }
            self.gone.formIntersection(ids)
        }
    }

    // MARK: Geometry

    /// One geometry for every state, so SwiftUI interpolates any change — lifting the stack, flying out — on the same modifiers.
    private func geometry(stackIndex: Int?, flight: Flight?) -> Geometry {
        if let flight {
            return Geometry(offset: flight.end, rotation: .degrees(flight.end.width / 20), zIndex: 10)
        }

        guard let stackIndex else {
            return Geometry(opacity: 0)
        }

        if self.dealsIn, !self.isDealt {
            let depth = CGFloat(stackIndex)
            return Geometry(
                offset: CGSize(width: 0, height: depth * Self.peek + Self.dealDrop),
                scale: 1 - depth * 0.1,
                opacity: stackIndex == self.visibleCount - 1 ? 0 : 1,
                zIndex: Double(4 - stackIndex),
            )
        }

        switch stackIndex {
        case 0:
            return Geometry(offset: self.drag, rotation: .degrees(self.drag.width / 20), zIndex: 4)
        default:
            // Scaled from the bottom edge, so every card behind peeks out by the same `peek`, whatever the card's height.
            let depth = CGFloat(stackIndex) - self.lift
            return Geometry(
                offset: CGSize(width: 0, height: depth * Self.peek),
                scale: 1 - depth * 0.1,
                opacity: stackIndex == self.visibleCount - 1 ? self.lift : 1,
                zIndex: Double(4 - stackIndex),
            )
        }
    }

    /// Points each card behind shows below the one in front.
    private static var peek: CGFloat {
        16
    }

    /// Points below its place a card starts from when the stack deals in: off any screen, so it needs no fade.
    private static var dealDrop: CGFloat {
        1400
    }

    /// The top card lands first and the rest slide in under it, so no card shows its word on the way.
    private func dealAnimation(stackIndex: Int?) -> Animation {
        .spring(duration: 0.5, bounce: 0).delay(Double(stackIndex ?? 0) * 0.07)
    }

    private func labelProgress(stackIndex: Int?, flight: Flight?) -> CGFloat {
        if flight != nil {
            return 1
        }

        return stackIndex == 0 ? min(abs(self.drag.width) / self.triggerThreshold, 1) : 0
    }

    // MARK: Dragging

    private func dragChanged(_ translation: CGSize) {
        self.lift = min(abs(translation.width) / self.triggerThreshold, 1)
        let passed = abs(translation.width) >= self.triggerThreshold
        if passed != self.thresholdPassed {
            self.thresholdPassed = passed
            if passed {
                self.onThresholdPassed?()
            }
        }
    }

    /// A flick counts even short of the threshold: where the card would coast to decides.
    private func dragEnded(translation: CGSize, predicted: CGSize, velocity: CGSize) {
        self.thresholdPassed = false
        let next = self.nextItem
        if hypot(translation.width, translation.height) < Self.tapSlop,
           hypot(predicted.width, predicted.height) < Self.tapSlop * 3 {
            self.settle()
            if let next {
                self.onTap?(next)
            }
            return
        }

        let decisive = abs(translation.width) >= self.triggerThreshold ? translation.width : predicted.width
        // `next` comes from state, not the last render: a fast second swipe can arrive before the stack redraws.
        guard abs(decisive) >= self.triggerThreshold, let item = next else {
            self.settle()
            return
        }

        self.fly(item, direction: CardSwipeDirection(offset: decisive), from: translation, velocity: velocity)
    }

    /// Lets the top card go: it springs back to the stack, and a flight started in the same turn adds to that spring,
    /// which is what gives the fly-out its kick.
    private func release() {
        withAnimation(.spring(duration: 0.3, bounce: 0)) {
            self.drag = .zero
        }
    }

    /// Lowers the cards underneath again when the top card wasn't swiped, on the spring that brings the top card back.
    private func settle() {
        guard self.lift != 0 else {
            return
        }

        withAnimation(.spring(duration: 0.3, bounce: 0)) {
            self.lift = 0
        }
    }

    /// The top card, read from state rather than the last render.
    private var nextItem: Item? {
        self.items.first { self.flying[$0.id] == nil && !self.gone.contains($0.id) }
    }

    private func fly(_ item: Item, direction: CardSwipeDirection, from translation: CGSize, velocity: CGSize) {
        let (flight, animation) = self.flight(from: translation, velocity: velocity, direction: direction)
        withAnimation(animation) {
            self.flying[item.id] = flight
            self.lift = 0
        } completion: {
            self.flying[item.id] = nil
            self.gone.insert(item.id)
            if self.flying.isEmpty, self.gone.count == self.items.count {
                self.onNoMoreCardsLeft?()
            }
        }
        self.onSwipeEnd?(item, direction)
    }

    /// Carries on from the finger: off screen along the swipe's direction, starting at the release speed, then easing out.
    private func flight(from start: CGSize, velocity: CGSize, direction: CardSwipeDirection) -> (Flight, Animation) {
        let sign: CGFloat = direction == .left ? -1 : 1
        let endX = sign * max(self.width, 400) * 1.4
        let distance = max(abs(endX - start.width), 1)
        let speed = max(abs(velocity.width), Self.minimumFlightSpeed)
        let slope = abs(velocity.width) > 1 ? velocity.height / velocity.width : 0
        let endY = start.height + min(max(slope * (endX - start.width), -400), 400)

        let duration = min(max(distance / speed * 1.4, 0.18), 0.35)
        // A cubic Bézier's starting slope is y1 / x1; matching it to speed × duration / distance keeps the release speed.
        let startSlope = speed * duration / distance
        let animation = Animation.timingCurve(0.25, min(0.25 * startSlope, 1), 0.5, 1, duration: duration)
        return (Flight(direction: direction, end: CGSize(width: endX, height: endY)), animation)
    }

    /// Points a touch may move and still count as a tap.
    private static var tapSlop: CGFloat {
        10
    }

    /// Points per second: a slow release still leaves briskly.
    private static var minimumFlightSpeed: CGFloat {
        1000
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

    /// A tap on the top card (the stack's own gesture tells taps from swipes, so the card needs none).
    public func onTap(_ action: @escaping (Item) -> Void) -> CardSwipeView {
        var copy = self
        copy.onTap = action
        return copy
    }

    /// Acts on each new command as if the top card had been tapped or swiped.
    public func commanded(by command: CardSwipeCommand?) -> CardSwipeView {
        var copy = self
        copy.command = command
        return copy
    }

    /// The cards rise into the stack one after another when it appears, the top one first.
    public func dealingIn(_ dealsIn: Bool) -> CardSwipeView {
        var copy = self
        copy.dealsIn = dealsIn
        return copy
    }

    public func onThresholdPassed(_ action: @escaping () -> Void) -> CardSwipeView {
        var copy = self
        copy.onThresholdPassed = action
        return copy
    }

}

public enum CardSwipeDirection: Equatable, Sendable {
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

/// Keep the button outside the immediate drag recognizer so one tap can never trigger both actions.
struct CardButtonKey: PreferenceKey {
    struct Target {
        let bounds: Anchor<CGRect>
        let title: String
        let perform: @MainActor () -> Void
    }

    static var defaultValue: Target? {
        nil
    }

    static func reduce(value: inout Target?, nextValue: () -> Target?) {
        value = value ?? nextValue()
    }
}
