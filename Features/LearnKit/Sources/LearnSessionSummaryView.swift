import ComponentKit
import SwiftUI
import WordModelKit

/// The end of a round: the score inside a ring that fills to the share remembered, what to look at again, and when the next review is.
struct LearnSessionSummaryView: View {

    let summary: LearnModel.Summary

    let onPlayAgain: () -> Void

    @State private var shownRatio = 0.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(self.color.opacity(0.15), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: self.shownRatio)
                    .stroke(self.color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(verbatim: "\(self.summary.score)/\(self.summary.total)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.5)
                    .padding(24)
            }
            .frame(width: 200, height: 200)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LearnKitStrings.Learn.Summary.score(self.summary.score, self.summary.total))

            Text(self.summary.message)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.top, 20)

            HStack(spacing: 10) {
                CountPill(count: self.summary.score, title: LearnKitStrings.Learn.know, systemImage: "checkmark", color: .green)
                CountPill(
                    count: self.summary.total - self.summary.score,
                    title: LearnKitStrings.Learn.stillLearning,
                    systemImage: "arrow.counterclockwise",
                    color: .orange,
                )
            }
            .padding(.top, 20)

            if !self.summary.missed.isEmpty {
                Text(self.summary.missed.map(\.term).formatted(.list(type: .and)))
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 32)
                    .padding(.top, 10)
            }

            if let next = self.summary.nextReviewAt {
                Text(LearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 16)
            }

            Button {
                self.onPlayAgain()
            } label: {
                Text(LearnKitStrings.Learn.playNext)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 20)
                    .fixedSize()
            }
            .buttonStyle(.glass)
            .padding(.top, 24)

            Spacer()
        }
        .sensoryFeedback(.success, trigger: self.shownRatio > 0)
        .onAppear {
            withAnimation(self.reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.1).delay(0.15)) {
                self.shownRatio = self.ratio
            }
        }
    }

    private var ratio: Double {
        Double(self.summary.score) / Double(max(self.summary.total, 1))
    }

    private var color: Color {
        switch self.ratio {
        case 0.7...:
            .green
        case 0.4..<0.7:
            .orange
        default:
            .red
        }
    }

}

private struct CountPill: View {

    let count: Int

    let title: String

    let systemImage: String

    let color: Color

    var body: some View {
        Label {
            Text(verbatim: "\(self.count) \(self.title)")
        } icon: {
            Image(systemName: self.systemImage)
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .foregroundStyle(self.color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(self.color.opacity(0.12), in: .capsule)
    }

}
