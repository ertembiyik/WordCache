#if os(macOS)
import SettingsKit
import SwiftUI

/// The Mac's menus: File adds a word, View switches tabs and shows or hides the sidebar.
struct AppCommands: Commands {

    let navigation: AppNavigation

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(WordCacheStrings.Intent.AddWord.title) {
                self.navigation.openCapture(startsListening: false)
            }
            .keyboardShortcut("n")
        }

        SidebarCommands()

        CommandGroup(before: .sidebar) {
            Button(WordCacheStrings.Tab.words) {
                self.navigation.tab = .words
            }
            .keyboardShortcut("1")

            Button(WordCacheStrings.Tab.packs) {
                self.navigation.tab = .packs
            }
            .keyboardShortcut("2")

            Button(WordCacheStrings.Tab.learn) {
                self.navigation.openLearn()
            }
            .keyboardShortcut("3")

            Button(SettingsKitStrings.Settings.statistics) {
                self.navigation.tab = .statistics
            }
            .keyboardShortcut("4")

            Divider()
        }
    }

}
#endif
