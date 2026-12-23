import LearningKit
import SwiftUI
import WordModelKit

struct WatchSummaryView: View {

    let summary: PracticeModel.Summary

    let isSelected: Bool

    let onPlayAgain: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 4) {
                Text(verbatim: "\(self.summary.score)/\(self.summary.total)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))

                Text(self.message)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if self.summary.canReplay {
                    Button(WatchLearnKitStrings.Learn.playNext, action: self.onPlayAgain)
                        .buttonStyle(.borderedProminent)
                        .tint(.blue)
                        .handGestureShortcut(.primaryAction, isEnabled: self.isSelected)
                        .padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var message: String {
        typealias Message = WatchLearnKitStrings.Learn.Message
        let options: [String] =
            switch self.summary.tier {
            case .perfect:
                [Message.perfect1, Message.perfect2, Message.perfect3]
            case .good:
                [Message.good1, Message.good2, Message.good3]
            case .okay:
                [Message.okay1, Message.okay2, Message.okay3]
            case .low:
                [Message.low1, Message.low2, Message.low3]
            }
        return self.summary.pickMessage(from: options)
    }

}
