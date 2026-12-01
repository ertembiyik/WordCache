public import SwiftUI
import UIKit

/// A settings row's icon: an SF Symbol on a coloured tile, drawn like an app icon (never a bare glyph).
public struct SettingsIcon: View {

    private let systemName: String

    private let color: UIColor

    @Environment(\.self) private var environment

    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 29

    public init(_ systemName: String, color: UIColor) {
        self.systemName = systemName
        self.color = color
    }

    public var body: some View {
        Image(uiImage: UIImage.symbolTile(
            systemName: self.systemName,
            color: self.color,
            side: self.side.rounded(),
            traitCollection: UITraitCollection { traits in
                traits.userInterfaceStyle = self.environment.colorScheme == .dark ? .dark : .light
                traits.displayScale = self.environment.displayScale
            },
        ))
        .accessibilityHidden(true)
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

}
