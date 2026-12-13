import FactoryKit
import LearningKit
import SwiftUI
import UniformTypeIdentifiers
import WordModelKit

struct PackShareView: View {
    let pack: WordPack
    let upload: () -> Void
    @Injected(\Container.vocabulary) private var vocabulary
    @State private var confirming = false

    var body: some View {
        Menu {
            if let id = self.pack.shareID, let url = try? PackClient.url(id) {
                ShareLink(item: url) { Label(WordsKitStrings.Packs.link, systemImage: "link") }
            } else {
                Button(WordsKitStrings.Packs.link, systemImage: "link") { self.confirming = true }
            }
            ShareLink(
                item: PackFile(pack: self.pack, vocabulary: self.vocabulary),
                preview: SharePreview(self.pack.title),
            ) {
                Label(WordsKitStrings.Packs.file, systemImage: "doc")
            }
        } label: {
            Label(WordsKitStrings.Packs.share, systemImage: "square.and.arrow.up")
        }
        .alert(WordsKitStrings.Packs.share, isPresented: self.$confirming) {
            Button(WordsKitStrings.Packs.link, action: self.upload)
            Button(WordsKitStrings.Packs.cancel, role: .cancel) { }
        } message: {
            Text(WordsKitStrings.Packs.upload)
        }
    }
}

private nonisolated struct PackFile: Transferable {
    let pack: WordPack
    let vocabulary: Vocabulary

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: UTType(exportedAs: "app.wordcache.pack", conformingTo: .json)) { file in
            try await file.vocabulary.snapshot(file.pack.id).document().data()
        }.suggestedFileName { file in
            file.pack.title.replacingOccurrences(of: "/", with: "-") + ".wordpack"
        }
    }
}
