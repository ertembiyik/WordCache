public import SwiftUI

public struct PackCover: View {
    @Environment(\.colorScheme) private var scheme
    private let color: Color
    private let symbol: String

    public init(starterKey: String?, title: String) {
        switch starterKey {
        case "everyday": (self.color, self.symbol) = (.yellow, "sun.max.fill")
        case "food": (self.color, self.symbol) = (.orange, "fork.knife")
        case "travel": (self.color, self.symbol) = (.blue, "airplane")
        case "home": (self.color, self.symbol) = (.mint, "house.fill")
        case "work": (self.color, self.symbol) = (.purple, "briefcase.fill")
        case "feelings": (self.color, self.symbol) = (.pink, "heart.fill")
        default:
            let palette: [Color] = [.indigo, .teal, .cyan, .orange, .purple, .pink]
            self.color = palette[title.utf8.reduce(0) { $0 + Int($1) } % palette.count]
            self.symbol = "rectangle.stack.fill"
        }
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let radius = width * 0.115
            let shape = RoundedRectangle(cornerRadius: radius)
            ZStack(alignment: .bottom) {
                shape.fill(self.color.gradient)
                    .frame(height: width * 0.68)
                    .overlay(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: radius * 0.7)
                            .fill(self.color)
                            .frame(width: width * 0.46, height: width * 0.22)
                            .offset(y: -width * 0.08)
                    }
                    .brightness(-0.12)
                self.sheet(width: width, angle: -5)
                self.sheet(width: width, angle: 4)
                shape.fill(self.color)
                    .overlay {
                        shape.fill(.linearGradient(
                            colors: [.white.opacity(self.scheme == .dark ? 0.22 : 0.45), .white.opacity(0.04)],
                            startPoint: .top,
                            endPoint: .bottom,
                        ))
                    }
                    .overlay { shape.strokeBorder(.white.opacity(0.32), lineWidth: width * 0.012) }
                    .shadow(color: .black.opacity(0.14), radius: width * 0.025, y: -width * 0.01)
                    .overlay {
                        Image(systemName: self.symbol)
                            .font(.system(size: width * 0.26, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.94))
                            .shadow(color: .black.opacity(0.13), radius: 1, y: 1)
                    }
                    .frame(height: width * 0.55)
            }
            .frame(width: width, height: proxy.size.height, alignment: .bottom)
            .compositingGroup()
            .saturation(0.8)
            .shadow(color: .black.opacity(0.13), radius: width * 0.025, y: width * 0.025)
        }
        .aspectRatio(1.25, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func sheet(width: CGFloat, angle: Double) -> some View {
        RoundedRectangle(cornerRadius: width * 0.06)
            .fill(.white.gradient)
            .frame(width: width * 0.82, height: width * 0.54)
            .shadow(color: .black.opacity(0.2), radius: 1)
            .rotationEffect(.degrees(angle))
            .padding(.bottom, width * 0.09)
    }
}
