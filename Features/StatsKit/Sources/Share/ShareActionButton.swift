import SwiftUI

/// One way to send a card: a symbol over its name.
struct ShareActionButton: View {

    let title: String

    let systemImage: String

    /// The colours of the app the action opens, top to bottom; nil for the plain look.
    var colors: [Color]?

    let action: () -> Void

    var body: some View {
        Button(action: self.action) {
            ShareActionLabel(title: self.title, systemImage: self.systemImage, colors: self.colors)
        }
        .buttonStyle(.plain)
    }

}
