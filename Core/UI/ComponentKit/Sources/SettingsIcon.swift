public import SwiftUI
import UIKit

/// A settings row's icon: an SF Symbol on a coloured tile, drawn like an app icon (never a bare glyph), or artwork
/// that already is a tile.
public struct SettingsIcon: View {

    private enum Content {
        case symbol(String, UIColor)
        case artwork(Image)
    }

    private let content: Content

    @Environment(\.self) private var environment

    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 29

    public init(_ systemName: String, color: UIColor) {
        self.content = .symbol(systemName, color)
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
            Image(uiImage: UIImage.symbolTile(
                systemName: systemName,
                color: color,
                side: self.side.rounded(),
                traitCollection: UITraitCollection { traits in
                    traits.userInterfaceStyle = self.environment.colorScheme == .dark ? .dark : .light
                    traits.displayScale = self.environment.displayScale
                },
            ))

        case .artwork(let artwork):
            artwork
                .resizable()
                .frame(width: self.side.rounded(), height: self.side.rounded())
        }
    }

}

extension Label where Title == Text, Icon == SettingsIcon {

    /// A settings row's title with its tile, laid out like Settings' own rows.
    public init(_ title: String, tile systemName: String, color: UIColor) {
        self.init {
            Text(title)
        } icon: {
            SettingsIcon(systemName, color: color)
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
