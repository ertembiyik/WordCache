#if os(iOS)
import CaptureKit
import ComponentKit
import FactoryKit
import LearnKit
import RemindersKit
import SettingsKit
import SQLiteData
import StatsKit
import SwiftUI
import WordModelKit
import WordsKit

/// iPhone and iPad: Words · Packs · Learn · +, with Capture and Settings as sheets.
struct TabsView: View {

    @Bindable var navigation: AppNavigation

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Environment(\.scenePhase) private var scenePhase

    @Injected(\Container.reminders) private var reminders

    var body: some View {
        TabView(selection: self.tabBinding) {
            Tab(WordCacheStrings.Tab.words, systemImage: "list.clipboard", value: AppNavigation.Tab.words) {
                WordsView(onOpenSettings: self.openSettings)
            }

            Tab(WordCacheStrings.Tab.packs, systemImage: "rectangle.stack", value: AppNavigation.Tab.packs) {
                PacksView(title: WordCacheStrings.Tab.packs, path: self.$navigation.packPath) { id, suggestion in
                    LearnView(packID: id) { suggestion }
                }
                .tabBarHidden(self.navigation.tab == .packs && !self.navigation.packPath.isEmpty)
            }

            Tab(WordCacheStrings.Tab.learn, systemImage: "globe.desk", value: AppNavigation.Tab.learn) {
                LearnView(onOpenSettings: self.openSettings) {
                    ShareProgressButton()
                }
            }

            Tab(WordCacheStrings.Tab.add, systemImage: "plus", value: AppNavigation.Tab.add, role: self.addTabRole) {
                Color.clear
            }
        }
        .sheet(item: self.$navigation.sheet) { sheet in
            switch sheet {
            case .capture(let startsListening):
                if let settings = self.settings {
                    CaptureView(
                        learnedLanguage: settings.selectedLanguage,
                        translationLanguage: settings.translationLanguage,
                        startsListening: startsListening,
                    )
                }

            case .settings:
                SettingsView {
                    StatisticsView()
                } archivedPage: {
                    if let settings = self.settings {
                        ArchivedWordsView(language: settings.selectedLanguage)
                            .id(settings.selectedLanguage)
                    }
                }
            }
        }
        .onChange(of: self.scenePhase) { _, phase in
            guard phase == .background else {
                return
            }

            Task {
                await self.reminders.reschedule()
            }
        }
    }

    /// The + tab is a button: it opens the capture sheet and leaves the current tab selected.
    private var tabBinding: Binding<AppNavigation.Tab> {
        Binding {
            self.navigation.tab
        } set: { tab in
            Haptics.selection()
            if tab == .add {
                self.openCapture()
            } else {
                self.navigation.tab = tab
            }
        }
    }

    /// The + sits apart from the other tabs: iOS 27 gives `.prominent` that treatment, iOS 26 gives it to `.search`.
    private var addTabRole: TabRole {
        if #available(iOS 27, *) {
            .prominent
        } else {
            .search
        }
    }

    private func openCapture() {
        self.navigation.openCapture(startsListening: false)
    }

    private func openSettings() {
        self.navigation.sheet = .settings
    }

}
#endif
