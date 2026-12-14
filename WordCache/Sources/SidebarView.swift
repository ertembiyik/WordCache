#if os(macOS)
import CaptureKit
import ComponentKit
import FactoryKit
import LearningKit
import LearnKit
import NavigatorUI
import RemindersKit
import SettingsKit
import SQLiteData
import StatsKit
import SwiftUI
import WordModelKit
import WordsKit

struct SidebarView: View {

    @Bindable var navigation: AppNavigation

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var compactFilters = false

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    @Environment(\.scenePhase) private var scenePhase

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.reminders) private var reminders

    var body: some View {
        NavigationSplitView {
            List(selection: self.$navigation.tab) {
                Label(WordCacheStrings.Tab.words, systemImage: "list.clipboard").tag(AppNavigation.Tab.words)
                Label(WordCacheStrings.Tab.packs, systemImage: "rectangle.stack").tag(AppNavigation.Tab.packs)
                Label(WordCacheStrings.Tab.learn, systemImage: "globe.desk").tag(AppNavigation.Tab.learn)
                Label(SettingsKitStrings.Settings.statistics, systemImage: "chart.bar").tag(AppNavigation.Tab.statistics)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 300)
        } detail: {
            if self.navigation.tab == .packs {
                PacksView(title: WordCacheStrings.Tab.packs, path: self.$navigation.packPath) { id, suggestion in
                    LearnView(packID: id) { suggestion }
                }
            } else {
                ManagedNavigationStack { self.detail }
            }
        }
        .toolbar {
            if self.navigation.tab != .learn {
                LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
            }
            if self.navigation.tab == .words {
                ToolbarItem(placement: .principal) {
                    WordsFilterPicker(selection: self.$navigation.wordsFilter, compact: self.compactFilters)
                }
            }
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
        switch self.navigation.tab {
        case .words:
            WordsBrowser(filter: self.navigation.wordsFilter)
                .onGeometryChange(for: Bool.self) { geometry in
                    // Below this width the five segments spill into toolbar overflow.
                    geometry.size.width < 860
                } action: { compact in
                    self.compactFilters = compact
                }
                .navigationTitle("")
                .toolbar(removing: .title)

        case .packs: EmptyView()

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
