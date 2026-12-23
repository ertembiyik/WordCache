import SwiftUI
import WordModelKit

/// The statistics page: one ring split between the stages by their share of the words, around how many words there are, over
/// each stage's count. It draws itself once each time the app is opened.
struct WatchRingsView: View {

    let counts: [Stage: Int]

    let dueCount: Int

    let streak: Int

    /// Owned by the app's root, so the ring is drawn once each time the app is opened, not each time this page is.
    @Binding var isDrawn: Bool

    let onOpenLearn: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    private var total: Int {
        self.counts.values.reduce(0, +)
    }

    var body: some View {
        VStack(spacing: 8) {
            self.ring
            self.legend
        }
        .padding(.horizontal, 10)
        .toolbar {
            WatchPageTitle(title: WatchLearnKitStrings.Statistics.title)
            if self.dueCount > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: self.onOpenLearn) {
                        HStack(spacing: 3) {
                            Image(systemName: "rectangle.portrait.on.rectangle.portrait.angled")
                                .font(.caption2.weight(.semibold))
                            Text(self.dueCount, format: .number)
                                .font(.footnote.weight(.bold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(Stage.learning.color)
                    }
                    .accessibilityLabel(WatchLearnKitStrings.Learn.title)
                    .accessibilityValue(Text(self.dueCount, format: .number))
                }
            } else if self.streak > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 2) {
                        Image(systemName: "flame.fill")
                            .font(.caption2.weight(.semibold))
                        Text(self.streak, format: .number)
                            .font(.footnote.weight(.bold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(Stage.learning.color)
                }
            }
        }
        // After the frame that has the words, or the ring would start out drawn.
        .onAppear {
            self.draw()
        }
        .onChange(of: self.canDraw) {
            self.draw()
        }
    }

    private func draw() {
        if self.canDraw {
            self.isDrawn = true
        }
    }

    /// The app is in front and its words have been read.
    private var canDraw: Bool {
        self.scenePhase == .active && self.total > 0
    }

    private var ring: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let lineWidth = side * 0.13
            let arcs = self.arcs(side: side, lineWidth: lineWidth)
            ZStack {
                if self.total == 0 {
                    Circle()
                        .stroke(.white.opacity(0.1), lineWidth: lineWidth)
                }

                ForEach(Array(arcs.enumerated()), id: \.element.stage) { index, arc in
                    Circle()
                        .trim(from: self.isDrawn ? arc.start : 0, to: self.isDrawn ? arc.end : 0)
                        .stroke(arc.stage.color.gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        // Later arcs come out from under the earlier ones instead of crossing over them.
                        .zIndex(-Double(index))
                        // Each sweeps round from the top to its place, one after another, once the app has opened.
                        .animation(
                            self.isDrawn ? .spring(duration: 0.8, bounce: 0.15).delay(0.45 + Double(index) * 0.18) : nil,
                            value: self.isDrawn,
                        )
                        .animation(.smooth(duration: 0.6), value: self.counts)
                }

                VStack(spacing: -2) {
                    Text(self.isDrawn ? self.total : 0, format: .number)
                        .font(.system(size: side * 0.26, weight: .bold, design: .rounded))
                        .contentTransition(.numericText(value: Double(self.total)))
                        .animation(self.isDrawn ? .smooth(duration: 0.8).delay(0.45) : nil, value: self.isDrawn)
                    Text(WatchLearnKitStrings.Words.title)
                        .font(.system(size: side * 0.1, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, lineWidth * 1.6)
                .accessibilityElement(children: .combine)
            }
            .padding(lineWidth / 2)
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var legend: some View {
        HStack(spacing: 0) {
            ForEach(Stage.allCases, id: \.self) { stage in
                HStack(spacing: 3) {
                    Image(systemName: stage.symbolName)
                        .font(.caption2.weight(.semibold))
                    Text(self.counts[stage] ?? 0, format: .number)
                        .font(.footnote.weight(.bold))
                        .contentTransition(.numericText())
                }
                .foregroundStyle(stage.color)
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel(stage.title)
                .accessibilityValue(Text(self.counts[stage] ?? 0, format: .number))
            }
        }
        .animation(.smooth(duration: 0.6), value: self.counts)
    }

    private struct Arc {
        let stage: Stage
        let start: Double
        let end: Double
    }

    /// Each stage with words gets its share of the circle, less a gap wide enough for the round ends not to touch. A
    /// stage without words keeps an empty arc, so every arc is there to animate when the words arrive.
    private func arcs(side: Double, lineWidth: Double) -> [Arc] {
        let circumference = (side - lineWidth) * .pi
        let gap = self.counts.values.count { $0 > 0 } > 1 ? (lineWidth + 3) / circumference : 0
        var start = 0.0
        return Stage.allCases.map { stage in
            let count = self.counts[stage] ?? 0
            guard count > 0 else {
                return Arc(stage: stage, start: start, end: start)
            }

            let share = Double(count) / Double(self.total)
            defer { start += share }
            let from = start + gap / 2
            return Arc(stage: stage, start: from, end: max(start + share - gap / 2, from + 0.001))
        }
    }

}
