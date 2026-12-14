import SwiftUI

#if os(iOS)
import UIKit

struct PublishedPackLink: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [self.url], applicationActivities: nil)
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) { }
}
#else
struct PublishedPackLink: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text(self.url.absoluteString).textSelection(.enabled)
            HStack {
                Button(WordsKitStrings.Packs.cancel, systemImage: "xmark") { self.dismiss() }.labelStyle(.iconOnly)
                ShareLink(item: self.url) { Label(WordsKitStrings.Packs.link, systemImage: "link") }
            }
        }.padding(24)
    }
}
#endif
