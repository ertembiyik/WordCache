import ComponentKit
import SwiftUI

/// A row that opens a web page, marked ↗ so it's clear it leaves the app.
struct ExternalLinkRow: View {

    let title: String

    let systemName: String

    let color: UIColor

    let url: URL

    var body: some View {
        Link(destination: self.url) {
            LabeledContent {
                Image(systemName: "arrow.up.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            } label: {
                Label(self.title, tile: self.systemName, color: self.color)
            }
        }
    }

}
