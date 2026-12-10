import SwiftUI
import WordModelKit

/// The period's words as a shop receipt: each word a line item with its translation as the price, a total, and a
/// torn edge.
struct ReceiptCardStyle: View {

    let card: StatsCard

    let label: String

    let count: Int

    let words: [Word]

    private static let ink = Color(red: 0.13, green: 0.13, blue: 0.15)

    var body: some View {
        ZStack {
            Color(red: 0.9, green: 0.89, blue: 0.86)

            VStack(spacing: 16) {
                Text(verbatim: "WORDCACHE")
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .tracking(5)

                VStack(spacing: 3) {
                    Text(self.card.language.titleWithFlag)
                        .font(.system(size: 17, weight: .semibold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let caption = self.card.caption {
                        Text(caption)
                            .font(.system(size: 13, design: .monospaced))
                            .opacity(0.6)
                    }
                }
                .textCase(.uppercase)

                self.dashes

                VStack(spacing: 14) {
                    ForEach(self.words) { word in
                        self.line(word.term, word.translation, isTotal: false)
                    }
                }

                self.dashes

                self.line(self.label, self.count.formatted(), isTotal: true)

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
            .frame(width: 300)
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

    private func line(_ title: String, _ value: String, isTotal: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .fontWeight(isTotal ? .regular : .bold)
                .textCase(isTotal ? .uppercase : nil)
                .layoutPriority(2)
            Spacer(minLength: 10)
                .frame(height: 1)
                .overlay {
                    Line()
                        .stroke(
                            Self.ink.opacity(0.35),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.1, 5]),
                        )
                }
            // Room goes to the word, then to the translation, and the dots take what is left: a stack would
            // otherwise split it evenly and cut the translation short beside a long row of dots.
            Text(value)
                .fontWeight(isTotal ? .bold : .regular)
                .layoutPriority(1)
        }
        .font(.system(size: isTotal ? 17 : 14, design: .monospaced))
        .lineLimit(1)
    }

    /// Decoration only: a fixed pattern, as on any receipt.
    private var barcode: some View {
        HStack(spacing: 3) {
            ForEach(Array([3, 1, 2, 1, 4, 1, 1, 3, 2, 1, 1, 4, 2, 1, 3, 1, 2].enumerated()), id: \.offset) { _, width in
                Rectangle()
                    .frame(width: CGFloat(width))
            }
        }
        .frame(height: 44)
        .frame(maxWidth: .infinity)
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
