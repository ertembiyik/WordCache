import MessageUI
import SwiftUI

/// The system's mail sheet, addressed and with the log attached.
struct FeedbackMailComposer: UIViewControllerRepresentable {

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {

        private let onFailure: () -> Void

        init(onFailure: @escaping () -> Void) {
            self.onFailure = onFailure
        }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult,
                                   error _: any Error?) {
            controller.dismiss(animated: true)
            if result == .failed {
                self.onFailure()
            }
        }

    }

    let log: FeedbackLog

    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFailure: self.onFailure)
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mail = FeedbackMail.composer(log: self.log.data)
        mail.mailComposeDelegate = context.coordinator
        return mail
    }

    func updateUIViewController(_: MFMailComposeViewController, context _: Context) { }

}

/// A log read for one feedback email.
struct FeedbackLog: Identifiable {

    let id = UUID()

    let data: Data

}
