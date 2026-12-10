import LearningKit
import SwiftUI
import WordModelKit

/// The game tab: a round of cards, then the score, or when the next game is.
struct WatchSessionView: View {

    /// Whether this page is the one on screen. Double Tap answers only then.
    let isSelected: Bool

    @State private var model = WatchLearnModel()

    var body: some View {
        self.content
            .containerBackground(self.tint.gradient.opacity(0.3), for: .tabView)
            .navigationTitle(WatchLearnKitStrings.Learn.title)
            .navigationBarTitleDisplayMode(.inline)
            // Swiping here starts from today's plan, unless a round is under way or its score is still up.
            .task(id: self.isSelected) {
                if self.isSelected, self.model.canStartOver {
                    await self.model.load()
                }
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

    /// The page takes the card's stage colour, and green once there is nothing left to answer.
    private var tint: Color {
        switch self.model.phase {
        case .loading:
            .clear
        case .session(let session):
            session.card?.word.stage.color ?? .clear
        case .caughtUp, .summary:
            Stage.mastered.color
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

        case .session(let session):
            if let card = session.card {
                WatchCardView(card: card, isRevealed: session.isRevealed, isSelected: self.isSelected) {
                    self.model.flip()
                } onGrade: { grade in
                    Task {
                        await self.model.grade(grade)
                    }
                }
            }

        case .summary(let summary):
            WatchSummaryView(summary: summary, isSelected: self.isSelected) {
                Task {
                    await self.model.load()
                }
            }
        }
    }

}
