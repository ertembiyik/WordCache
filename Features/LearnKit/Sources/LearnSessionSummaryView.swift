import LearningKit
import SwiftUI

struct LearnSessionSummaryView<Accessory: View>: View {

    let summary: PracticeModel.Summary
    let isPack: Bool

    let onPlayAgain: () -> Void

    @ViewBuilder let accessory: Accessory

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

            SummaryActionsLayout {
                if self.summary.canReplay {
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
                }
                if !self.isPack {
                    self.accessory
                }
            }
            .padding(.top, 16)
            .padding(.horizontal, 24)

            if self.isPack {
                self.accessory.frame(maxWidth: 380).padding(.horizontal, 20)
            }
            Spacer()
        }
    }

}
