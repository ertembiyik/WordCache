import LearningKit
import SwiftUI

struct CaughtUpView: View {

    let stats: LearningStats

    let onAddWord: () -> Void

    var body: some View {
        if self.stats.wordCount == 0 {
            ContentUnavailableView {
                Label(LearnKitStrings.Learn.Empty.title, systemImage: "character.book.closed")
            } description: {
                Text(LearnKitStrings.Learn.Empty.description)
            } actions: {
                Button(LearnKitStrings.Learn.Empty.action, action: self.onAddWord)
                    .buttonStyle(.glassProminent)
            }
        } else {
            ContentUnavailableView {
                Label(LearnKitStrings.Learn.CaughtUp.title, systemImage: "checkmark.seal.fill")
            } description: {
                VStack(spacing: 8) {
                    if let next = self.stats.nextReviewAt {
                        Text(LearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                    }
                    if self.stats.streakDays > 0 {
                        Label(LearnKitStrings.Learn.streak(self.stats.streakDays), systemImage: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                }
            } actions: {
                Button(LearnKitStrings.Learn.Empty.action, action: self.onAddWord)
                    .buttonStyle(.glass)
            }
        }
    }

}
