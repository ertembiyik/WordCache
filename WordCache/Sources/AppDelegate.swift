import FactoryKit
import RemindersKit
import TipJarKit
import UserNotifications
import WordsKit
#if os(macOS)
import AppKit
import MCPServerKit
#else
import UIKit
#endif

final class AppDelegate: NSObject, UNUserNotificationCenterDelegate {

    var navigation: AppNavigation?

    private func didFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        // Lets RevenueCat finish a tip an earlier launch left unfinished.
        Container.shared.tipJarManager().configure()
        #if os(macOS)
        Container.shared.mcpServer().confirmPackAction = PackConfirmation.request
        Container.shared.mcpServer().startIfEnabled()
        #endif
    }

    /// A reminder tapped opens today's practice.
    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.notification.request.identifier.hasPrefix(Reminders.identifierPrefix) else {
            return
        }

        if let id = Reminders.packID(for: response.notification.request.identifier) {
            self.navigation?.show(.study(id))
        } else {
            self.navigation?.openLearn()
        }
    }

    /// While WordCache is open there's nothing to remind about.
    func userNotificationCenter(_: UNUserNotificationCenter,
                                willPresent _: UNNotification) async -> UNNotificationPresentationOptions {
        []
    }

}

#if os(macOS)
extension AppDelegate: NSApplicationDelegate {

    func applicationDidFinishLaunching(_: Notification) {
        self.didFinishLaunching()
    }

}
#else
extension AppDelegate: UIApplicationDelegate {

    func application(_: UIApplication, didFinishLaunchingWithOptions _: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        self.didFinishLaunching()
        return true
    }

}
#endif
