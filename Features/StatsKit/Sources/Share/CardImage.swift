import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// A rendered card, ready to hand to another app.
nonisolated struct CardImage: Identifiable, Sendable {

    let id = UUID()

    let png: Data

}

extension CardImage {

    /// Renders the card at three times its design size, 1080 by 1920.
    @MainActor
    init?(rendering card: StatsCard, locale: Locale, layoutDirection: LayoutDirection) {
        let content = StatsCardView(card: card)
            .environment(\.locale, locale)
            .environment(\.layoutDirection, layoutDirection)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        #if os(iOS)
        guard let png = renderer.uiImage?.pngData() else {
            return nil
        }
        #else
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            return nil
        }
        #endif

        self.init(png: png)
    }

}

nonisolated extension CardImage: Transferable {

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { image in
            image.png
        }
        .suggestedFileName("WordCache")
    }

}
