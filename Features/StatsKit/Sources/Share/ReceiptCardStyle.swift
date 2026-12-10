import SwiftUI
import WordModelKit

/// The numbers as a shop receipt: monospaced lines with dotted leaders, a torn edge, and the period's reviews as a
/// barcode.
struct ReceiptCardStyle: View {

    let card: StatsCard

    private static let ink = Color(red: 0.13, green: 0.13, blue: 0.15)

    var body: some View {
        ZStack {
            Color(red: 0.9, green: 0.89, blue: 0.86)

            VStack(spacing: 18) {
                Text(verbatim: "WORDCACHE")
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .tracking(5)

                VStack(spacing: 3) {
                    Text(self.card.language.titleWithFlag)
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(self.card.range)
                        .font(.system(size: 13, design: .monospaced))
                        .opacity(0.6)
                }
                .textCase(.uppercase)

                self.dashes

                VStack(spacing: 16) {
                    self.line(StatsKitStrings.Statistics.Metric.added, self.card.added.formatted())
                    self.line(StatsKitStrings.Statistics.Metric.reviewed, self.card.reviewed.formatted())
                    self.line(StatsKitStrings.Statistics.Metric.mastered, self.card.mastered.formatted())
                }

                self.dashes

                VStack(spacing: 16) {
                    self.line(StatsKitStrings.Statistics.AllTime.words, self.card.words.formatted())
                    if let remembered = self.card.rememberedText {
                        self.line(StatsKitStrings.Statistics.AllTime.remembered, remembered)
                    }
                }

                self.dashes

                self.barcode

                Text(self.card.date, format: .dateTime.day().month(.abbreviated).year())
                    .font(.system(size: 12, design: .monospaced))
                    .textCase(.uppercase)
                    .opacity(0.6)
            }
            .foregroundStyle(Self.ink)
            .padding(.horizontal, 22)
            .padding(.top, 30)
            .padding(.bottom, 40)
            .frame(width: 284)
            .background(.white, in: TornEdge())
            .shadow(color: .black.opacity(0.16), radius: 14, y: 8)
            .rotationEffect(.degrees(1.5))
        }
        .environment(\.colorScheme, .light)
    }

    private var dashes: some View {
        Line()
            .stroke(Self.ink.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            .frame(height: 1)
    }

    private func line(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .textCase(.uppercase)
                .lineLimit(1)
                .layoutPriority(1)
            Line()
                .stroke(Self.ink.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.1, 5]))
                .frame(minWidth: 12)
                .frame(height: 1)
            Text(value)
                .fontWeight(.bold)
                .layoutPriority(1)
        }
        .font(.system(size: 17, design: .monospaced))
        .minimumScaleFactor(0.7)
    }

    /// A bar per day or month, as wide as that day was busy.
    private var barcode: some View {
        let peak = max(self.card.activity.max() ?? 0, 1)
        return HStack(spacing: 3) {
            ForEach(Array(self.card.activity.enumerated()), id: \.offset) { _, count in
                Rectangle()
                    .frame(width: 1.5 + 5 * CGFloat(count) / CGFloat(peak))
                Rectangle()
                    .frame(width: 1)
            }
        }
        .frame(height: 56)
        .frame(maxWidth: .infinity)
        .clipped()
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

/// A rectangle whose bottom edge is torn into teeth.
nonisolated private struct TornEdge: Shape {

    func path(in rect: CGRect) -> Path {
        let tooth: CGFloat = 8
        let count = max(Int(rect.width / tooth), 1)
        let width = rect.width / CGFloat(count)
        return Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - tooth))
            for index in 0..<count {
                let x = rect.maxX - CGFloat(index) * width
                path.addLine(to: CGPoint(x: x - width / 2, y: rect.maxY))
                path.addLine(to: CGPoint(x: x - width, y: rect.maxY - tooth))
            }
            path.closeSubpath()
        }
    }

}
