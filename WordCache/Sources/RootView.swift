import CaptureKit
import ComponentKit
import FactoryKit
import LearnKit
import OnboardingKit
import RemindersKit
import SettingsKit
import SQLiteData
import StatsKit
import SwiftUI
import WordModelKit
import WordsKit

struct RootView: View {

    @Bindable var navigation: AppNavigation

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Environment(\.scenePhase) private var scenePhase

    @Injected(\Container.reminders) private var reminders

    /// Unspecified follows the device.
    private var interfaceStyle: UIUserInterfaceStyle {
        switch self.settings?.appearance {
        case .light:
            .light
        case .dark:
            .dark
        case .system, nil:
            .unspecified
        }
    }

    var body: some View {
        ZStack {
            if self.settings?.hasSeenOnboarding == false {
                OnboardingView()
                    .transition(.opacity)
            } else {
                self.tabs
                    .transition(.opacity)
            }
        }
        // Set on the windows, not as a preferred colour scheme: that one doesn't restyle a sheet that's already open.
        .onChange(of: self.interfaceStyle, initial: true) { _, style in
            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                for window in scene.windows {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
        .animation(.smooth(duration: 0.35), value: self.settings?.hasSeenOnboarding)
        .onChange(of: self.settings?.hasSeenOnboarding) { _, hasSeen in
            // Settings asked to replay the introduction: its sheet makes way.
            if hasSeen == false {
                self.navigation.sheet = nil
            }
        }
    }

    private var tabs: some View {
        TabView(selection: self.tabBinding) {
            Tab(WordCacheStrings.Tab.words, systemImage: "list.clipboard", value: AppNavigation.Tab.words) {
                WordsView(onOpenSettings: self.openSettings)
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
