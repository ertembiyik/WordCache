#if os(iOS)
import UIKit

/// Opens Instagram's story composer with the card as the background. Instagram only accepts this from an app with
/// a Meta app id, which a build provides as `INSTAGRAM_APP_ID`; without one the option isn't offered.
enum InstagramStory {

    private static var url: URL? {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "InstagramAppID") as? String, !id.isEmpty else {
            return nil
        }

        return URL(string: "instagram-stories://share?source_application=\(id)")
    }

    static var isAvailable: Bool {
        self.url.map(UIApplication.shared.canOpenURL) ?? false
    }

    static func share(_ image: CardImage) {
        guard let url = self.url else {
            return
        }

        // Instagram reads the image from the pasteboard; it expires so it doesn't linger for other apps.
        UIPasteboard.general.setItems(
            [["com.instagram.sharedSticker.backgroundImage": image.png]],
            options: [.expirationDate: Date().addingTimeInterval(300)],
        )
        UIApplication.shared.open(url)
    }

}
#endif
