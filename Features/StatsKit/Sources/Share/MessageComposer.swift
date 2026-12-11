#if os(iOS)
import MessageUI
import SwiftUI

/// The system's message sheet with the card attached.
struct MessageComposer: UIViewControllerRepresentable {

    final class Coordinator: NSObject, MFMessageComposeViewControllerDelegate {

        func messageComposeViewController(_ controller: MFMessageComposeViewController,
                                          didFinishWith _: MessageComposeResult) {
            controller.dismiss(animated: true)
        }

    }

    static var isAvailable: Bool {
        MFMessageComposeViewController.canSendAttachments()
    }

    let image: CardImage

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> MFMessageComposeViewController {
        let controller = MFMessageComposeViewController()
        controller.messageComposeDelegate = context.coordinator
        controller.addAttachmentData(self.image.png, typeIdentifier: "public.png", filename: "WordCache.png")
        return controller
    }

    func updateUIViewController(_: MFMessageComposeViewController, context _: Context) { }

}
#endif
