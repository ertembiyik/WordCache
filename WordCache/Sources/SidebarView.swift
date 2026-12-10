#if os(macOS)
import CaptureKit
import ComponentKit
import FactoryKit
import LearningKit
import LearnKit
import RemindersKit
import SettingsKit
import SQLiteData
import StatsKit
import SwiftUI
import WordModelKit
import WordsKit

/// The Mac's window: words by stage, practice and statistics in the sidebar, the selected one beside it. The toolbar
/// holds the language being learned and the + that adds a word; Settings has its own window.
struct SidebarView: View {

    @Bindable var navigation: AppNavigation

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    @Environment(\.scenePhase) private var scenePhase

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.reminders) private var reminders

    var body: some View {
        NavigationSplitView {
            List(selection: self.$navigation.section) {
                Section(WordCacheStrings.Tab.words) {
                    WordsSidebarRows { filter in
                        AppNavigation.Section.words(filter)
                    }
                }

                Section {
                    Label(WordCacheStrings.Tab.learn, systemImage: "globe.desk")
                        .tag(AppNavigation.Section.learn)
                    Label(SettingsKitStrings.Settings.statistics, systemImage: "chart.bar")
                        .tag(AppNavigation.Section.statistics)
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 300)
        } detail: {
            NavigationStack {
                self.detail
            }
        }
        .toolbar {
            LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
            ToolbarItem(placement: .primaryAction) {
                Button(WordCacheStrings.Intent.AddWord.title, systemImage: "plus") {
                    self.navigation.openCapture(startsListening: false)
                }
                .help(WordCacheStrings.Intent.AddWord.title)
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
            }
        }
        .task {
            self.languages = await SupportedLanguages.load()
        }
        .onChange(of: self.scenePhase) { _, phase in
            // A Mac window leaves the foreground without the app going to the background.
            guard phase != .active else {
                return
            }

            Task {
                await self.reminders.reschedule()
            }
        }
        .errorAlert(self.$error)
    }

    @ViewBuilder
    private var detail: some View {
        switch self.navigation.section ?? .words(.all) {
        case .words(let filter):
            WordsBrowser(filter: filter)

        case .learn:
            LearnView {
                ShareProgressButton()
            }
            .navigationTitle(WordCacheStrings.Tab.learn)

        case .statistics:
            StatisticsView()
        }
    }

    private var languageBinding: Binding<Locale.Language> {
        Binding {
            self.settings?.selectedLanguage ?? Locale.Language(identifier: "en")
        } set: { language in
            do {
                try self.vocabulary.updateSettings { $0.selectedLanguage = language }
            } catch {
                self.error = error
            }
        }
    }

}
#endif
