import SwiftUI

/// A statistics card at its design size, 360 by 640: the share screen scales it down and the renderer scales it up.
struct StatsCardView: View {

    static let size = CGSize(width: 360, height: 640)

    let card: StatsCard

    var body: some View {
        Group {
            switch self.card.content {
            case .words(let label, let count, let words, .indexCard):
                IndexCardStyle(card: self.card, label: label, count: count, words: words)
            case .words(let label, let count, let words, .receipt):
                ReceiptCardStyle(card: self.card, label: label, count: count, words: words)
            case .milestone(let number, let label):
                MilestoneCardStyle(card: self.card, number: number, label: label)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .dynamicTypeSize(.large)
    }

}
