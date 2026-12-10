#if os(macOS)
import SettingsKit
import SwiftUI
import WordsKit

/// The Mac's menus: File adds a word, View goes to the sidebar's places and shows or hides the sidebar.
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
                self.navigation.section = .words(.all)
            }
            .keyboardShortcut("1")

            Button(WordCacheStrings.Tab.learn) {
                self.navigation.openLearn()
            }
            .keyboardShortcut("2")

            Button(SettingsKitStrings.Settings.statistics) {
                self.navigation.section = .statistics
            }
            .keyboardShortcut("3")

            Divider()
        }
    }

}
#endif
