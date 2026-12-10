import LearningKit
import SwiftUI
import WordModelKit

/// One round of practice, pushed from the list: cards, then the score.
struct WatchSessionView: View {

    @State private var model = WatchLearnModel()

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        self.content
            .task {
                await self.model.load()
            }
            .alert(
                WatchLearnKitStrings.Common.error,
                isPresented: Binding { self.model.error != nil } set: { _ in self.model.error = nil },
            ) {
                Button(WatchLearnKitStrings.Common.ok) { }
            } message: {
                Text(self.model.error?.localizedDescription ?? "")
            }
    }

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()

        case .caughtUp(let stats):
            ContentUnavailableView {
                Label(WatchLearnKitStrings.Learn.CaughtUp.title, systemImage: "checkmark.seal")
            } description: {
                if let next = stats.nextReviewAt {
                    Text(WatchLearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                }
            }
            .containerBackground(Stage.mastered.color.gradient.opacity(0.3), for: .navigation)

        case .session(let session):
            if let card = session.card {
                WatchCardView(card: card, isRevealed: session.isRevealed) {
                    self.model.flip()
                } onGrade: { grade in
                    Task {
                        await self.model.grade(grade)
                    }
                }
            }

        case .summary(let summary):
            WatchSummaryView(summary: summary) {
                Task {
                    await self.model.load()
                }
            }
        }
    }

}
