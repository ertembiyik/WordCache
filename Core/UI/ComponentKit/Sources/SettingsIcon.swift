public import SwiftUI

/// A settings row's icon: an SF Symbol on a coloured tile, drawn like an app icon (never a bare glyph), or artwork
/// that already is a tile.
public struct SettingsIcon: View {

    private enum Content {
        case symbol(String, PlatformColor)
        case symbolOnWhite(String, AngularGradient)
        case glyph(PlatformImage, PlatformColor)
        case artwork(Image)
    }

    private let content: Content

    @Environment(\.self) private var environment

    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 29

    public init(_ systemName: String, color: PlatformColor) {
        self.content = .symbol(systemName, color)
    }

    public init(_ systemName: String, onWhite gradient: AngularGradient) {
        self.content = .symbolOnWhite(systemName, gradient)
    }

    /// A template image, such as another service's mark, drawn white on the tile.
    public init(glyph: PlatformImage, color: PlatformColor) {
        self.content = .glyph(glyph, color)
    }

    public init(artwork: Image) {
        self.content = .artwork(artwork)
    }

    public var body: some View {
        self.image
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var image: some View {
        switch self.content {
        case .symbol(let systemName, let color):
            #if os(iOS)
            Image(uiImage: UIImage.symbolTile(
                systemName: systemName,
                color: color,
                side: self.side.rounded(),
                traitCollection: self.traitCollection,
            ))
            #else
            self.tile(color) {
                Image(systemName: systemName)
                    .font(.system(size: self.side * 0.55, weight: .semibold))
            }
            #endif

        case .symbolOnWhite(let systemName, let gradient):
            let side = self.side.rounded()
            let shape = RoundedRectangle(cornerRadius: side * 0.2237)
            shape.fill(.white)
                .frame(width: side, height: side)
                .overlay {
                    Image(systemName: systemName)
                        .font(.system(size: side * 0.68, weight: .medium))
                        .imageScale(.medium)
                        .foregroundStyle(gradient)
                }
                .overlay { shape.strokeBorder(.black.opacity(0.09), lineWidth: 1 / self.environment.displayScale) }

        case .glyph(let glyph, let color):
            #if os(iOS)
            Image(uiImage: UIImage.tile(
                glyph: glyph,
                fill: .color(color),
                side: self.side.rounded(),
                traitCollection: self.traitCollection,
            ))
            #else
            self.tile(color) {
                Image(nsImage: glyph)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: self.side * 0.6, height: self.side * 0.6)
            }
            #endif

        case .artwork(let artwork):
            artwork
                .resizable()
                .frame(width: self.side.rounded(), height: self.side.rounded())
        }
    }

    #if os(iOS)
    private var traitCollection: UITraitCollection {
        UITraitCollection { traits in
            traits.userInterfaceStyle = self.environment.colorScheme == .dark ? .dark : .light
            traits.displayScale = self.environment.displayScale
        }
    }
    #else
    /// The Mac's tile, drawn by SwiftUI in the shape and proportions of iOS's.
    private func tile(_ color: NSColor, @ViewBuilder glyph: () -> some View) -> some View {
        RoundedRectangle(cornerRadius: self.side.rounded() * 0.2237)
            .fill(Color(nsColor: color).gradient)
            .frame(width: self.side.rounded(), height: self.side.rounded())
            .overlay {
                glyph()
                    .foregroundStyle(.white)
            }
    }
    #endif

}

extension Label where Title == Text, Icon == SettingsIcon {

    /// A settings row's title with its tile, laid out like Settings' own rows.
    public init(_ title: String, tile systemName: String, color: PlatformColor) {
        self.init {
            Text(title)
        } icon: {
            SettingsIcon(systemName, color: color)
        }
    }

    /// The same row with a template image on the tile.
    public init(_ title: String, tileGlyph glyph: PlatformImage, color: PlatformColor) {
        self.init {
            Text(title)
        } icon: {
            SettingsIcon(glyph: glyph, color: color)
        }
    }

    /// The same row with artwork that already is a tile.
    public init(_ title: String, tileArtwork artwork: Image) {
        self.init {
            Text(title)
        } icon: {
            SettingsIcon(artwork: artwork)
        }
    }

}
