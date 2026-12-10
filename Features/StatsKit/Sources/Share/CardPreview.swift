import SwiftUI

/// The card scaled to fit the page, with the corners of something you could hold.
struct CardPreview: View {

    let card: StatsCard

    var body: some View {
        GeometryReader { proxy in
            let size = StatsCardView.size
            let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
            StatsCardView(card: self.card)
                .clipShape(.rect(cornerRadius: 30))
                .scaleEffect(scale)
                .frame(width: size.width * scale, height: size.height * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }

}
