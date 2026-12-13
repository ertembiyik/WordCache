import ComponentKit
import FactoryKit
import LearningKit
import SwiftUI
import UniformTypeIdentifiers
import WordModelKit

struct PackShareView: View {
    let snapshot: PackSnapshot
    @Environment(\.dismiss) private var dismiss
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.packClient) private var client
    @State private var error: any Error?
    @State private var phase = Phase.ready

    enum Phase: Equatable {
        case ready
        case uploading
        case published(URL)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                switch self.phase {
                case .ready:
                    Button(WordsKitStrings.Packs.link, systemImage: "link") { self.phase = .uploading }
                case .uploading: ProgressView()
                case .published(let url):
                    ShareLink(item: url) { Label(WordsKitStrings.Packs.link, systemImage: "link") }
                    Text(url.absoluteString).font(.caption).textSelection(.enabled)
                }
                ShareLink(item: PackFile(snapshot: self.snapshot), preview: SharePreview(self.snapshot.pack.title)) {
                    Label(WordsKitStrings.Packs.file, systemImage: "doc")
                }
            }.padding(24).frame(minWidth: 300, minHeight: 180)
                .navigationTitle(WordsKitStrings.Packs.share)
                .toolbar {
                    ToolbarItem(placement: .sheetClose) {
                        Button(WordsKitStrings.Packs.cancel) { self.dismiss() }.disabled(self.phase == .uploading)
                    }
                }
                .task(id: self.phase) {
                    guard self.phase == .uploading else {
                        return
                    }
                    do { self.phase = .published(try await self.vocabulary.share(self.snapshot, using: self.client)) }
                    catch {
                        self.phase = .ready
                        self.error = error
                    }
                }.errorAlert(self.$error)
        }.presentationDetents([.medium]).interactiveDismissDisabled(self.phase == .uploading)
    }
}

private nonisolated struct PackFile: Transferable {
    let snapshot: PackSnapshot

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: UTType(exportedAs: "app.wordcache.pack", conformingTo: .json)) { file in
            try file.snapshot.document().data()
        }.suggestedFileName { file in
            file.snapshot.pack.title.replacingOccurrences(of: "/", with: "-") + ".wordpack"
        }
    }
}
