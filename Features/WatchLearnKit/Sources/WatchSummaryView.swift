import SwiftUI
import WordModelKit

struct WatchSummaryView: View {

    let summary: WatchLearnModel.Summary

    let isSelected: Bool

    let onPlayAgain: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 4) {
                Text(verbatim: "\(self.summary.score)/\(self.summary.total)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))

                Text(self.summary.message)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button(WatchLearnKitStrings.Learn.playNext, action: self.onPlayAgain)
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                    .handGestureShortcut(.primaryAction, isEnabled: self.isSelected)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)
        }
    }

}
