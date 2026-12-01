public import SwiftUI

/// A word's way to mastered, 0...1, as a ring with the percentage inside.
public struct ProgressRingView: View {

    private let progress: Double

    private let size: CGFloat

    private let lineWidth: CGFloat

    public init(progress: Double, size: CGFloat = 36, lineWidth: CGFloat = 4) {
        self.progress = progress
        self.size = size
        self.lineWidth = lineWidth
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(self.progressColor.opacity(0.2), lineWidth: self.lineWidth)
                .frame(width: self.size, height: self.size)

            Circle()
                .trim(from: 0, to: self.normalizedProgress)
                .stroke(
                    self.progressColor,
                    style: StrokeStyle(lineWidth: self.lineWidth, lineCap: .round),
                )
                .rotationEffect(.degrees(-90))
                .frame(width: self.size, height: self.size)

            Text("\(self.progressPercent)%")
                .minimumScaleFactor(0.01)
                .font(.system(size: self.size * 0.27, weight: .semibold, design: .rounded))
                .foregroundStyle(self.progressColor)
                .padding(2)
        }
        .accessibilityLabel(ComponentKitStrings.ProgressRing.accessibilityLabel)
        .accessibilityValue(self.normalizedProgress.formatted(.percent.precision(.fractionLength(0))))
    }

    private var normalizedProgress: Double {
        min(max(self.progress, 0), 1)
    }

    private var progressPercent: Int {
        Int((self.normalizedProgress * 100).rounded())
    }

    private var progressColor: Color {
        switch self.normalizedProgress {
        case 0..<0.4:
            .red
        case 0..<0.75:
            .yellow
        default:
            .green
        }
    }

}
