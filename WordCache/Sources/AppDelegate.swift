import FactoryKit
import RemindersKit
import TipJarKit
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    var navigation: AppNavigation?

    func application(_: UIApplication, didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        // Lets RevenueCat finish a tip an earlier launch left unfinished.
        Container.shared.tipJarManager().configure()
        return true
    }

    /// A reminder tapped opens today's practice.
    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.notification.request.identifier.hasPrefix(Reminders.identifierPrefix) else {
            return
        }

        self.navigation?.openLearn()
    }

    /// While WordCache is open there's nothing to remind about.
    func userNotificationCenter(_: UNUserNotificationCenter,
                                willPresent _: UNNotification) async -> UNNotificationPresentationOptions {
        []
    }

}
