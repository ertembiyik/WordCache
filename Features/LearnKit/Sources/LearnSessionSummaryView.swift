import SwiftUI

struct LearnSessionSummaryView: View {

    let summary: LearnModel.Summary

    let onPlayAgain: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text(verbatim: "\(self.summary.score)/\(self.summary.total)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(self.summary.message)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.top, 8)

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
            .padding(.top, 16)

            Spacer()
        }
    }

}
