public import SwiftUI

/// A dashed hairline between plain rows.
public struct DashedDivider: View {

    public init() { }

    public var body: some View {
        Line()
            .stroke(.separator, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 5]))
            .frame(height: 1)
            .accessibilityHidden(true)
    }

}

nonisolated private struct Line: Shape {

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }

}
