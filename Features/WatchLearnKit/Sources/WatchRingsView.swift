import SwiftUI
import WordModelKit

/// The first page: a ring for each stage, filled by its share of the words, around how many words there are.
struct WatchRingsView: View {

    let counts: [Stage: Int]

    private var total: Int {
        self.counts.values.reduce(0, +)
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let lineWidth = side * 0.11
            ZStack {
                ForEach(Array(Stage.allCases.enumerated()), id: \.element) { index, stage in
                    let share = self.total == 0 ? 0 : Double(self.counts[stage] ?? 0) / Double(self.total)
                    ZStack {
                        Circle()
                            .stroke(stage.color.opacity(0.2), lineWidth: lineWidth)
                        Circle()
                            .trim(from: 0, to: share)
                            .stroke(stage.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    // Each ring sits inside the last, a hairline apart.
                    .padding(lineWidth / 2 + CGFloat(index) * (lineWidth + 2))
                    .accessibilityElement()
                    .accessibilityLabel(stage.title)
                    .accessibilityValue(Text(self.counts[stage] ?? 0, format: .number))
                }

                Text(self.total, format: .number)
                    .font(.system(size: side * 0.2, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .accessibilityLabel(WatchLearnKitStrings.Words.all)
                    .accessibilityValue(Text(self.total, format: .number))
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 8)
        .animation(.smooth(duration: 0.6), value: self.counts)
    }

}
