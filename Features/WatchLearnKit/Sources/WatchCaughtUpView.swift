import LearningKit
import SwiftUI
import WordModelKit

struct WatchCaughtUpView: View {

    let stats: LearningStats

    var body: some View {
        if self.stats.wordCount == 0 {
            ContentUnavailableView(
                WatchLearnKitStrings.Learn.Empty.title,
                systemImage: "doc.append",
                description: Text(WatchLearnKitStrings.Learn.Empty.description),
            )
        } else {
            ContentUnavailableView {
                Label(WatchLearnKitStrings.Learn.CaughtUp.title, systemImage: "checkmark.seal")
            } description: {
                if let next = self.stats.nextReviewAt {
                    Text(WatchLearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                }
            }
            .containerBackground(Stage.mastered.color.gradient.opacity(0.3), for: .navigation)
        }
    }

}
