public import SwiftUI

public struct PackCover: View {
    @Environment(\.colorScheme) private var scheme
    private let word: String?
    private let count: Int
    private let tint: CardTint

    public init(word: String?, count: Int, tint: CardTint) {
        self.word = word
        self.count = count
        self.tint = tint
    }

    public var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let colors = self.sideColors
            ZStack {
                if self.count >= 3 {
                    self.card(colors.0, height: height * 0.78)
                        .rotationEffect(.degrees(-13))
                        .offset(x: -height * 0.28, y: height * 0.04)
                }
                if self.count >= 2 {
                    self.card(colors.1, height: height * 0.78)
                        .rotationEffect(.degrees(13))
                        .offset(x: height * (self.count == 2 ? 0.15 : 0.28), y: height * 0.04)
                }
                self.card(self.tint, height: height * 0.84)
                    .overlay {
                        Text(self.word ?? "").font(.system(size: height * 0.125, weight: .bold, design: .rounded))
                            .lineLimit(3).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                            .padding(height * 0.055)
                    }
                    .rotationEffect(.degrees(self.count == 2 ? -7 : 0))
                    .offset(x: self.count == 2 ? -height * 0.15 : 0, y: -height * 0.035)
            }
            .frame(width: proxy.size.width, height: height)
        }
        .aspectRatio(1.45, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private var sideColors: (CardTint, CardTint) {
        switch self.tint {
        case .butter: (.rose, .sky)
        case .peach: (.butter, .mint)
        case .rose: (.lilac, .peach)
        case .lilac: (.sky, .rose)
        case .sky: (.mint, .lilac)
        case .mint: (.sky, .butter)
        }
    }

    private func card(_ tint: CardTint, height: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: height * 0.15)
        return shape.fill(tint.fill(for: self.scheme))
            .overlay { shape.strokeBorder(tint.bezel(for: self.scheme), lineWidth: height * 0.028) }
            .frame(width: height * 0.76, height: height)
            .shadow(color: .black.opacity(0.12), radius: height * 0.045, y: height * 0.025)
    }
}
