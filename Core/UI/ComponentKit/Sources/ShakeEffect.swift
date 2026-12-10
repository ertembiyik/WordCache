public import SwiftUI

/// Shakes a view sideways once each time `attempts` grows, the system's "that didn't work" gesture.
public struct ShakeEffect: GeometryEffect {

    public var animatableData: CGFloat

    public init(attempts: Int) {
        self.animatableData = CGFloat(attempts)
    }

    public func effectValue(size _: CGSize) -> ProjectionTransform {
        let offset = 8 * sin(self.animatableData * .pi * 4)
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }

}

extension View {

    public func shake(attempts: Int) -> some View {
        self.modifier(ShakeEffect(attempts: attempts))
            .animation(.linear(duration: 0.4), value: attempts)
    }

}
