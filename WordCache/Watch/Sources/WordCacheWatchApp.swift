import RemindersKit
import SQLiteData
import SwiftUI
import UserNotifications
import WatchKit
import WatchLearnKit
import WordModelKit

/// The Apple Watch app: its own database, synced with the person's other devices through their private iCloud.
@main
struct WordCacheWatchApp: App {

    @WKApplicationDelegateAdaptor private var appDelegate: WatchAppDelegate

    private static let navigation = WatchNavigation()

    init() {
        prepareDependencies {
            // swiftlint:disable:next force_try
            try! $0.bootstrapDatabase()
        }
        #if DEBUG
        Task {
            await SampleWords.seedIfRequested()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            WatchLearnView(navigation: Self.navigation)
                .onAppear {
                    self.appDelegate.navigation = Self.navigation
                }
        }
    }

}

private final class WatchAppDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {

    var navigation: WatchNavigation?

    func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        // Wake the Watch on silent iCloud pushes so the complication reflects edits from other devices.
        WKApplication.shared().registerForRemoteNotifications()
    }

    func userNotificationCenter(_: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.notification.request.identifier.hasPrefix(Reminders.identifierPrefix) else {
            return
        }

        await MainActor.run {
            self.navigation?.openLearn()
        }
    }

    func userNotificationCenter(_: UNUserNotificationCenter,
                                willPresent _: UNNotification) async -> UNNotificationPresentationOptions {
        []
    }

}
