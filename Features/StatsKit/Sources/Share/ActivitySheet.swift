#if os(iOS)
import SwiftUI
import UIKit

/// The system share sheet for a card: every app that takes an image, such as messengers and AirDrop.
struct ActivitySheet: UIViewControllerRepresentable {

    let image: CardImage

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [UIImage(data: self.image.png) ?? UIImage()], applicationActivities: nil)
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) { }

}
#endif
