public import SwiftUI
public import WordModelKit

extension WordPack.Tint {
    public var swatch: Color {
        switch self {
        case .indigo: .indigo
        case .blue: .blue
        case .teal: .teal
        case .mint: .mint
        case .yellow: .yellow
        case .orange: .orange
        case .pink: .pink
        case .purple: .purple
        case .rgb(let red, let green, let blue):
            Color(.sRGB, red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255)
        }
    }
}

public struct PackCover: View {
    @Environment(\.colorScheme) private var scheme
    public let tint: WordPack.Tint
    private let icon: WordPack.Icon
    private var color: Color {
        self.tint.swatch
    }

    private var ink: Color {
        if case .rgb(let red, let green, let blue) = self.tint,
           3 * Int(red) + 6 * Int(green) + Int(blue) > 1700 {
            return .black.opacity(0.65)
        }
        return .white.opacity(0.94)
    }

    public init(starterKey: String?, title: String, color: WordPack.Tint? = nil, icon: WordPack.Icon? = nil) {
        let theme: (WordPack.Tint, WordPack.Icon)
        switch starterKey {
        case "everyday": theme = (.yellow, .sun)
        case "food": theme = (.orange, .food)
        case "travel": theme = (.blue, .airplane)
        case "home": theme = (.mint, .house)
        case "work": theme = (.purple, .work)
        case "feelings": theme = (.pink, .heart)
        case "plans": theme = (.teal, .coffee)
        case "reactions": theme = (.indigo, .chat)
        case "nuance": theme = (.orange, .leaf)
        case "idioms": theme = (.purple, .bolt)
        case "cafe": theme = (.orange, .coffee)
        case "concert": theme = (.indigo, .music)
        case "lost": theme = (.blue, .globe)
        case "friends": theme = (.pink, .chat)
        case "cooking": theme = (.mint, .food)
        case "film": theme = (.purple, .star)
        case "messages": theme = (.teal, .bolt)
        case "market": theme = (.orange, .house)
        case "outdoors": theme = (.mint, .leaf)
        case "stories": theme = (.blue, .book)
        case "boundaries": theme = (.indigo, .chat)
        case "pitch": theme = (.purple, .work)
        case "support": theme = (.pink, .heart)
        case "humor": theme = (.yellow, .sun)
        case "secondhand": theme = (.teal, .stack)
        default:
            let palette: [WordPack.Tint] = [.indigo, .teal, .blue, .orange, .purple, .pink]
            theme = (palette[title.utf8.reduce(0) { $0 + Int($1) } % palette.count], .stack)
        }
        self.tint = color ?? theme.0
        self.icon = icon ?? theme.1
    }

    public var thumbnail: some View {
        self.frame(width: 70, height: 56)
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
                        Image(systemName: self.icon.rawValue)
                            .font(.system(size: width * 0.26, weight: .semibold))
                            .foregroundStyle(self.ink)
                            .shadow(color: .black.opacity(0.13), radius: 1, y: 1)
                    }
                    .frame(height: width * 0.55)
            }
            .frame(width: width, height: proxy.size.height, alignment: .bottom)
            .compositingGroup()
            .saturation(WordPack.Tint.presets.contains(self.tint) ? 0.8 : 1)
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
