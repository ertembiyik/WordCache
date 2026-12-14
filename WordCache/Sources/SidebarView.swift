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

/// The Mac's window: Words, Learn and Statistics switched in the toolbar's centre, beside the language being learned
/// and the + that adds a word. The sidebar only narrows the words, so it is there for the Words tab alone; Settings has
/// its own window.
struct SidebarView: View {

    @Bindable var navigation: AppNavigation

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    /// What the person chose for the Words tab; the other tabs have no sidebar. Not `.automatic`, which would keep the
    /// sidebar closed after another tab closed it.
    @State private var sidebarVisibility = NavigationSplitViewVisibility.all

    @Environment(\.scenePhase) private var scenePhase

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.reminders) private var reminders

    var body: some View {
        NavigationSplitView(columnVisibility: self.columnVisibility) {
            List(selection: self.$navigation.wordsFilter) {
                WordsSidebarRows()
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 300)
            .toolbar(removing: self.navigation.tab == .words ? nil : .sidebarToggle)
        } detail: {
            if self.navigation.tab == .packs {
                PacksView(title: WordCacheStrings.Tab.packs, path: self.$navigation.packPath) { id, suggestion in
                    LearnView(packID: id) { suggestion }
                }
            } else {
                NavigationStack { self.detail }
            }
        }
        .toolbar {
            if self.navigation.tab != .learn {
                LanguageTitleMenu(languages: self.languages, selection: self.languageBinding)
            }
            ToolbarItem(placement: .principal) {
                Picker(selection: self.$navigation.tab) {
                    Text(WordCacheStrings.Tab.words).tag(AppNavigation.Tab.words)
                    Text(WordCacheStrings.Tab.packs).tag(AppNavigation.Tab.packs)
                    Text(WordCacheStrings.Tab.learn).tag(AppNavigation.Tab.learn)
                    Text(SettingsKitStrings.Settings.statistics).tag(AppNavigation.Tab.statistics)
                } label: {
                    EmptyView()
                }
                .pickerStyle(.segmented)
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
            WordsBrowser(filter: self.navigation.wordsFilter ?? .all)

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

    private var columnVisibility: Binding<NavigationSplitViewVisibility> {
        Binding {
            self.navigation.tab == .words ? self.sidebarVisibility : .detailOnly
        } set: { visibility in
            guard self.navigation.tab == .words else {
                return
            }

            self.sidebarVisibility = visibility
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
