import ExamplesKit
import FactoryKit
import OnboardingKit
import SQLiteData
import SwiftUI
import WordModelKit

/// The introduction until it has been seen, then the app: tabs on iPhone and iPad, a sidebar in the Mac's window.
struct RootView: View {

    @Bindable var navigation: AppNavigation

    let phase: ScenePhase

    @Injected(\Container.exampleQueue) private var examples

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    var body: some View {
        ZStack {
            if self.settings?.hasSeenOnboarding == false {
                OnboardingView()
                    .transition(.opacity)
            } else {
                self.main
                    .transition(.opacity)
            }
        }
        .onChange(of: self.exampleState, initial: true) { _, state in
            if let state {
                self.examples.setState(state)
            }
        }
        .onChange(of: self.settings?.appearance ?? .system, initial: true) { _, appearance in
            AppearanceOverride.apply(appearance)
        }
        .animation(.smooth(duration: 0.35), value: self.settings?.hasSeenOnboarding)
        .onChange(of: self.settings?.hasSeenOnboarding) { _, hasSeen in
            // Settings asked to replay the introduction: its sheet makes way.
            if hasSeen == false {
                self.navigation.sheet = nil
            }
        }
    }

    private var exampleState: ExampleQueue.State? {
        guard self.settings?.exampleSentencesEnabled == true else {
            return .paused
        }
        guard ExampleQueue.isAvailable else {
            return .unavailable
        }
        switch self.phase {
        case .active: return .active
        case .background: return .paused
        default: return nil
        }
    }

    private var main: some View {
        #if os(macOS)
        SidebarView(navigation: self.navigation)
        #else
        TabsView(navigation: self.navigation)
        #endif
    }

}
