import SwiftUI

struct CatalogButton<Label: View>: View {
    let preview: () -> Void
    let add: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: self.preview) { self.label }
            .buttonStyle(.plain)
            .contextMenu {
                Button(WordsKitStrings.Packs.preview, systemImage: "eye", action: self.preview)
                Button(WordsKitStrings.Packs.add, systemImage: "plus", action: self.add)
            }
    }
}
