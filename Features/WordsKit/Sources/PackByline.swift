import SwiftUI
import WordModelKit

struct PackByline: View {
    let author: String?
    let learn: String
    let speak: String

    var body: some View {
        HStack {
            if let author {
                Text(WordsKitStrings.Packs.from(author))
                Text(verbatim: "·")
            }
            Text(WordsKitStrings.Packs.pair(
                Locale.Language(identifier: self.learn).displayName,
                Locale.Language(identifier: self.speak).displayName,
            ))
        }.font(.subheadline).foregroundStyle(.secondary)
    }
}
