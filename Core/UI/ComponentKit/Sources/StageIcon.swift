public import SwiftUI
public import WordModelKit

/// A word's stage as a status icon: a dashed ring while new, a ring whose pie fills on the way to mastered, a filled tick once there.
public struct StageIcon: View {

    private let stage: Stage

    private let progress: Double

    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 20

    /// `progress` is how far a learning word is from mastered, 0...1.
    public init(stage: Stage, progress: Double = 0.5) {
        self.stage = stage
        self.progress = progress
    }

    public var body: some View {
        let lineWidth = self.side * 0.1
        ZStack {
            switch self.stage {
            case .new:
                // Twelve dashes around the ring's centre line.
                let dash = (self.side - lineWidth) * .pi / 24
                Circle()
                    .strokeBorder(style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt, dash: [dash, dash]))

            case .learning:
                Circle()
                    .strokeBorder(lineWidth: lineWidth)
                // A sliver at least, and never a full disc: that's mastered.
                Pie(progress: min(max(self.progress, 0.12), 0.88))
                    .padding(lineWidth * 2.2)

            case .mastered:
                Circle()
                Image(systemName: "checkmark")
                    .font(.system(size: self.side * 0.5, weight: .heavy))
                    .foregroundStyle(Color(uiColor: .systemBackground))
            }
        }
        .foregroundStyle(self.stage.color)
        .frame(width: self.side, height: self.side)
        .animation(.smooth(duration: 0.3), value: self.progress)
        .accessibilityElement()
        .accessibilityLabel(self.stage.title)
    }

}

nonisolated private struct Pie: Shape {

    var progress: Double

    var animatableData: Double {
        get { self.progress }
        set { self.progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path { path in
            let center = CGPoint(x: rect.midX, y: rect.midY)
            path.move(to: center)
            path.addArc(
                center: center,
                radius: min(rect.width, rect.height) / 2,
                startAngle: .degrees(-90),
                endAngle: .degrees(-90 + 360 * self.progress),
                clockwise: false,
            )
            path.closeSubpath()
        }
    }

}

extension Stage {

    public var title: String {
        switch self {
        case .new:
            ComponentKitStrings.Stage.new
        case .learning:
            ComponentKitStrings.Stage.learning
        case .mastered:
            ComponentKitStrings.Stage.mastered
        }
    }

    public var color: Color {
        switch self {
        case .new:
            .blue
        case .learning:
            .orange
        case .mastered:
            .green
        }
    }

}
