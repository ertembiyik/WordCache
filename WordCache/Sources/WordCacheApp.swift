import AppIntents
import SQLiteData
import SwiftUI
import WordModelKit
#if os(macOS)
import SettingsKit
#endif

@main
struct WordCacheApp: App {

    #if os(macOS)
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    #else
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    #endif

    /// Not `@State`: state makes an observable object when a view first reads it, so the one `init` handed to the
    /// Add Word intent was never the one on screen.
    private static let navigation = AppNavigation()

    @Environment(\.scenePhase) private var phase

    init() {
        prepareDependencies {
            // swiftlint:disable:next force_try
            try! $0.bootstrapDatabase()
        }
        let navigation = Self.navigation
        AppDependencyManager.shared.add(dependency: navigation)
        WordCacheShortcuts.updateAppShortcutParameters()
        #if DEBUG
        Task {
            await SampleWords.seedIfRequested()
        }
        #endif
    }

    var body: some Scene {
        #if os(macOS)
        // One window, as the app has one vocabulary; the server and reminders carry on while it's closed.
        Window(Self.name, id: "main") {
            self.root
                .frame(minWidth: 720, minHeight: 480)
        }
        .defaultSize(width: 960, height: 640)
        .commands {
            AppCommands(navigation: Self.navigation)
            HelpCommands()
        }

        Settings {
            SettingsView()
        }
        #else
        WindowGroup {
            self.root
        }
        #endif
    }

    private var root: some View {
        RootView(navigation: Self.navigation, phase: self.phase)
            .onAppear {
                self.appDelegate.navigation = Self.navigation
            }
    }

    #if os(macOS)
    private static let name = "WordCache"
    #endif

}
