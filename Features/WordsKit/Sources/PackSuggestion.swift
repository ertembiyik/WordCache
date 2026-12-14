import ComponentKit
import LearningKit
import SQLiteData
public import SwiftUI
import WordModelKit

public struct PackSuggestion: View {
    @Fetch(PacksRequest()) private var rows = [PacksRequest.Row]()
    let id: UUID
    let add: (StarterPack) -> Void
    let preview: (StarterPack) -> Void

    init(id: UUID, preview: @escaping (StarterPack) -> Void, add: @escaping (StarterPack) -> Void) {
        self.add = add
        self.id = id
        self.preview = preview
    }

    public var body: some View {
        if let pack = PackDiscovery.next(after: self.id, rows: self.rows) {
            let cover = PackCover(starterKey: pack.id, title: pack.document.title)
            CatalogButton(preview: { self.preview(pack) }, add: { self.add(pack) }) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(verbatim: "\(WordsKitStrings.Packs.tryNext) · \(pack.level.title)").font(.subheadline.bold())
                        .foregroundStyle(.secondary)
                    CatalogRow(pack: pack)
                }.padding(16).background(cover.tint.swatch.opacity(0.14), in: .rect(cornerRadius: 22))
            }.padding(.vertical, 16)
        }
    }
}
