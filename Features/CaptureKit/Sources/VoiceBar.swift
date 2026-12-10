import SwiftUI

/// While listening: a dotted line that slides left the whole time, so it's clear voice mode is on; the voice raises
/// its dots into bars as they come in on the right.
struct VoiceBar: View {

    /// Read here, not in the sheet, so a new level redraws only the bar.
    let model: CaptureModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pitch: CGFloat = 5

    private static let barWidth: CGFloat = 2

    private static let dotHeight: CGFloat = 3

    private static let maxHeight: CGFloat = 24

    /// How far from each end the dots fade out.
    private static let fadeWidth: CGFloat = 18

    var body: some View {
        let levels = self.model.voice
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                self.draw(levels, in: &context, size: size, date: timeline.date)
            }
        }
        // A canvas doesn't mirror on its own; right to left, new levels come in from the left.
        .flipsForRightToLeftLayoutDirection(true)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement()
        .accessibilityLabel(CaptureKitStrings.Capture.listening)
    }

    private func draw(_ levels: VoiceLevels, in context: inout GraphicsContext, size: CGSize, date: Date) {
        let elapsed = date.timeIntervalSince(levels.updatedAt) / VoiceLevels.interval
        // How far the newest level has come in from the right edge, 0 to 1; it stops there if the next one is late.
        let step = self.reduceMotion ? 1 : CGFloat(min(max(elapsed, 0), 1))
        let values = levels.values
        let count = Int(size.width / Self.pitch) + 2

        for index in 0..<count {
            let x = size.width + Self.pitch / 2 - (CGFloat(index) + step) * Self.pitch
            var value = CGFloat(index < values.count ? values[values.count - 1 - index] : 0)
            if index == 0 {
                value *= step
            }
            let edgeFade = min(x, size.width - x, Self.fadeWidth) / Self.fadeWidth
            guard edgeFade > 0 else {
                continue
            }

            let height = Self.dotHeight + value * (Self.maxHeight - Self.dotHeight)
            let rect = CGRect(
                x: x - Self.barWidth / 2,
                y: (size.height - height) / 2,
                width: Self.barWidth,
                height: height,
            )
            context.fill(
                Path(roundedRect: rect, cornerRadius: Self.barWidth / 2),
                with: .color(.red.opacity((0.45 + 0.55 * min(value * 4, 1)) * edgeFade)),
            )
        }
    }

}
