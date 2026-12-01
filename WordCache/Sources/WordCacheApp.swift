import AppIntents
import FactoryKit
import SQLiteData
import SwiftUI
import WordModelKit

@main
struct WordCacheApp: App {

    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate

    @State private var navigation = AppNavigation()

    init() {
        let database = Container.shared.database()
        prepareDependencies {
            $0.defaultDatabase = database
        }
        let navigation = self.navigation
        AppDependencyManager.shared.add(dependency: navigation)
        WordCacheShortcuts.updateAppShortcutParameters()
        #if DEBUG
        SampleWords.seedIfRequested()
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
