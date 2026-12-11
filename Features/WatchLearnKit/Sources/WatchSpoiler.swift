import SwiftUI

/// Moving speckles over hidden text, as on iPhone. Drawn here because a watch has no emitter layer.
struct WatchSpoiler: View {

    /// Speckles per square point, the iPhone spoiler's density.
    private static let density = 0.15

    /// Points a speckle can drift in its one-second life.
    private static let drift = 20.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: self.reduceMotion || self.isLuminanceReduced)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let count = Int(size.width * size.height * Self.density)
                for index in 0..<count {
                    // Each speckle starts its life at its own moment, so they never all change at once.
                    let clock = time + Self.unit(index, 0)
                    let age = clock - clock.rounded(.down)
                    let life = index &* 7919 &+ Int(clock.rounded(.down))
                    let angle = Self.unit(life, 3) * 2 * .pi
                    let distance = Self.unit(life, 4) * Self.drift * age
                    let center = CGPoint(
                        x: Self.unit(life, 1) * size.width + cos(angle) * distance,
                        y: Self.unit(life, 2) * size.height + sin(angle) * distance,
                    )
                    let opacity = Self.unit(life, 5) * sin(age * .pi)
                    context.fill(
                        Path(ellipseIn: CGRect(x: center.x - 0.6, y: center.y - 0.6, width: 1.2, height: 1.2)),
                        with: .color(.white.opacity(opacity * 0.7)),
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// A repeatable value in 0..<1 for a seed and a channel.
    private static func unit(_ seed: Int, _ channel: Int) -> Double {
        var value = UInt64(bitPattern: Int64(seed)) &* 0x9E37_79B9_7F4A_7C15 &+ UInt64(channel) &* 0xBF58_476D_1CE4_E5B9
        value ^= value >> 31
        value &*= 0x94D0_49BB_1331_11EB
        value ^= value >> 29
        return Double(value >> 11) / Double(1 << 53)
    }

}
