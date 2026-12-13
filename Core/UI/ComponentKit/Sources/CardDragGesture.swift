import SwiftUI
#if os(iOS)
import UIKit.UIGestureRecognizerSubclass
#endif

/// Where a card drag stood when the finger or pointer lifted.
struct CardDragRelease {
    let translation: CGSize
    /// Points per second.
    let velocity: CGSize

    /// Where the drag would coast to: a quarter of a second at the release velocity, as SwiftUI's `DragGesture` predicts.
    var predicted: CGSize {
        CGSize(
            width: self.translation.width + self.velocity.width * 0.25,
            height: self.translation.height + self.velocity.height * 0.25,
        )
    }
}

extension View {

    /// A drag that starts at the first touch and reports every move in the frame it happens. One of `onEnded` and
    /// `onCancelled` closes every drag.
    func onCardDrag(onChanged: @escaping (CGSize) -> Void,
                    onEnded: @escaping (CardDragRelease) -> Void,
                    onCancelled: @escaping () -> Void) -> some View {
        #if os(iOS)
        self.gesture(CardPan(onChanged: onChanged, onEnded: onEnded, onCancelled: onCancelled))
        #else
        self.modifier(CardPointerDrag(onChanged: onChanged, onEnded: onEnded, onCancelled: onCancelled))
        #endif
    }

}

#if os(iOS)
/// A recognizer of our own, not `DragGesture`: iOS makes a gesture wait up to 90 ms for the system's own gestures to
/// step aside before it may begin (measured, iOS 27.2), then starts it from where the finger is by then, so the card
/// would start late and jump. The card never waits for another gesture to fail.
private struct CardPan: UIGestureRecognizerRepresentable {

    let onChanged: (CGSize) -> Void

    let onEnded: (CardDragRelease) -> Void

    let onCancelled: () -> Void

    func makeUIGestureRecognizer(context _: Context) -> ImmediateDragGestureRecognizer {
        ImmediateDragGestureRecognizer()
    }

    func handleUIGestureRecognizerAction(_ recognizer: ImmediateDragGestureRecognizer, context _: Context) {
        switch recognizer.state {
        case .began, .changed:
            self.onChanged(recognizer.translation)
        case .ended:
            self.onEnded(CardDragRelease(translation: recognizer.translation, velocity: recognizer.velocity))
        case .cancelled, .failed:
            self.onCancelled()
        default:
            break
        }
    }

}

/// A drag that begins at touch-down and follows one finger. It runs beside every other recognizer on the touch: the
/// card's long-press menu, and the system's own.
private final class ImmediateDragGestureRecognizer: UIGestureRecognizer {

    private(set) var translation = CGSize.zero

    private var touch: UITouch?

    private var start = CGPoint.zero

    /// Where the finger was over the last moments, for the release velocity.
    private var samples = [(time: TimeInterval, point: CGPoint)]()

    override func canPrevent(_ other: UIGestureRecognizer) -> Bool {
        // A right swipe in a pushed study round must not also pop the navigation stack.
        guard other is UIPanGestureRecognizer else {
            return false
        }
        var responder: UIResponder? = self.view
        while let current = responder {
            if let navigation = current as? UINavigationController {
                return other === navigation.interactiveContentPopGestureRecognizer
            }
            responder = current.next
        }
        return false
    }

    override func canBePrevented(by _: UIGestureRecognizer) -> Bool {
        false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with _: UIEvent) {
        guard self.touch == nil, let touch = touches.first else {
            return
        }

        self.touch = touch
        self.start = touch.location(in: nil)
        self.samples = [(touch.timestamp, self.start)]
        self.translation = .zero
        self.state = .began
    }

    override func touchesMoved(_ touches: Set<UITouch>, with _: UIEvent) {
        guard let touch = self.touch, touches.contains(touch) else {
            return
        }

        self.record(touch)
        self.state = .changed
    }

    override func touchesEnded(_ touches: Set<UITouch>, with _: UIEvent) {
        guard let touch = self.touch, touches.contains(touch) else {
            return
        }

        self.record(touch)
        self.state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with _: UIEvent) {
        guard let touch = self.touch, touches.contains(touch) else {
            return
        }

        self.state = .cancelled
    }

    override func reset() {
        super.reset()
        self.touch = nil
    }

    private func record(_ touch: UITouch) {
        let point = touch.location(in: nil)
        self.translation = CGSize(width: point.x - self.start.x, height: point.y - self.start.y)
        self.samples.append((touch.timestamp, point))
        self.samples.removeAll { touch.timestamp - $0.time > Self.velocityWindow }
    }

    /// Points per second, averaged over the last `velocityWindow`; a finger that stopped before lifting has none.
    var velocity: CGSize {
        guard let first = self.samples.first, let last = self.samples.last, last.time - first.time > 0.001 else {
            return .zero
        }

        let seconds = last.time - first.time
        return CGSize(width: (last.point.x - first.point.x) / seconds, height: (last.point.y - first.point.y) / seconds)
    }

    /// Seconds of movement the release velocity is taken over: 0.07 lands within 6% of `DragGesture`'s velocity on the
    /// same swipes (measured), which the fly-out was tuned on.
    private static var velocityWindow: TimeInterval {
        0.07
    }

}
#endif

#if os(macOS)
private struct CardPointerDrag: ViewModifier {

    let onChanged: (CGSize) -> Void

    let onEnded: (CardDragRelease) -> Void

    let onCancelled: () -> Void

    /// SwiftUI resets it when the drag ends or is cancelled; a cancel has no `onEnded`.
    @GestureState private var isDragging = false

    @State private var hasEnded = true

    func body(content: Content) -> some View {
        content
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating(self.$isDragging) { _, isDragging, _ in
                        isDragging = true
                    }
                    .onChanged { value in
                        self.hasEnded = false
                        self.onChanged(value.translation)
                    }
                    .onEnded { value in
                        self.hasEnded = true
                        self.onEnded(CardDragRelease(translation: value.translation, velocity: value.velocity))
                    }
            )
            .onChange(of: self.isDragging) { _, isDragging in
                if !isDragging, !self.hasEnded {
                    self.hasEnded = true
                    self.onCancelled()
                }
            }
    }

}
#endif
