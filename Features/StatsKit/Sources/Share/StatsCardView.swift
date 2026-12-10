import SwiftUI

/// A statistics card at its design size, 360 by 640: the share screen scales it down and the renderer scales it up.
struct StatsCardView: View {

    static let size = CGSize(width: 360, height: 640)

    let card: StatsCard

    let style: StatsCard.Style

    var body: some View {
        Group {
            switch self.style {
            case .indexCard:
                IndexCardStyle(card: self.card)
            case .tiles:
                TilesCardStyle(card: self.card)
            case .receipt:
                ReceiptCardStyle(card: self.card)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .dynamicTypeSize(.large)
    }

}
