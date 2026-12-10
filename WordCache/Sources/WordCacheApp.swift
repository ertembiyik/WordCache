import AppIntents
import SQLiteData
import SwiftUI
import WordModelKit

@main
struct WordCacheApp: App {

    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate

    @State private var navigation = AppNavigation()

    init() {
        prepareDependencies {
            // swiftlint:disable:next force_try
            try! $0.bootstrapDatabase()
        }
        let navigation = self.navigation
        AppDependencyManager.shared.add(dependency: navigation)
        WordCacheShortcuts.updateAppShortcutParameters()
        #if DEBUG
        Task {
            await SampleWords.seedIfRequested()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView(navigation: self.navigation)
                .onAppear {
                    self.appDelegate.navigation = self.navigation
                }
        }
    }

}
