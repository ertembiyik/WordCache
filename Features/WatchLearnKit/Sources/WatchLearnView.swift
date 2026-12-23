import DueForecastKit
import FactoryKit
import LearningKit
import OSLog
import SQLiteData
public import SwiftUI
import WidgetKit
import WordModelKit

/// The Watch app: three pages the Digital Crown moves between, each under its title: the statistics, the game and the words. Until iCloud brings the first words there is only
/// the empty screen.
public struct WatchLearnView: View {

    /// How long a first launch waits for iCloud to start bringing words before saying there are none.
    private static let firstSyncPatience = Duration.seconds(15)

    @Bindable private var navigation: WatchNavigation

    @FetchAll(
        Word.where { !$0.isArchived }
            .group(by: \.sourceLanguage)
            .select(\.sourceLanguage)
    ) private var languages: [Locale.Language]

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WatchWordsRequest.Value()

    @Fetch(DueForecastRequest()) private var forecast = DueForecast()

    @State private var stage: Stage?

    @State private var error: any Error?

    /// Whether the statistics ring has drawn itself since the app was opened.
    @State private var isRingDrawn = false

    @Environment(\.scenePhase) private var scenePhase

    /// False until iCloud has answered once, or has been given long enough to.
    @State private var hasWaitedForSync = false

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.syncEngine) private var syncEngine

    public init(navigation: WatchNavigation = WatchNavigation()) {
        self._navigation = Bindable(navigation)
    }

    public var body: some View {
        Group {
            if self.languages.isEmpty {
                WatchWordsEmptyView(isLoading: self.isWaitingForSync)
            } else {
                // One stack around the pages: each page gives it its title, its corner buttons and its background.
                NavigationStack {
                    TabView(selection: self.$navigation.tab) {
                        WatchRingsView(
                            counts: self.response.counts,
                            dueCount: self.forecast.count(at: Date()),
                            streak: self.response.streak,
                            isDrawn: self.$isRingDrawn,
                        ) {
                            self.navigation.openLearn()
                        }
                        .tag(WatchNavigation.Tab.statistics)
                        WatchSessionView(
                            isSelected: self.navigation.tab == .game,
                            language: self.settings?.selectedLanguage,
                        )
                        .tag(WatchNavigation.Tab.game)
                        WatchWordsView(
                            languages: self.languages,
                            response: self.response,
                            stage: self.$stage,
                            error: self.$error,
                        )
                        .tag(WatchNavigation.Tab.words)
                    }
                    .tabViewStyle(.verticalPage)
                }
            }
        }
        .fontDesign(.rounded)
        .onOpenURL { url in
            if url.scheme == "wordcache", url.host() == "learn" {
                self.navigation.openLearn()
            }
        }
        .task(id: WordsTrigger(language: self.settings?.selectedLanguage, stage: self.stage, hasWords: !self.languages.isEmpty)) {
            await self.load()
        }
        .alert(
            WatchLearnKitStrings.Common.error,
            isPresented: Binding { self.error != nil } set: { _ in self.error = nil },
        ) {
            Button(WatchLearnKitStrings.Common.ok) { }
        } message: {
            Text(self.error?.localizedDescription ?? "")
        }
        .task {
            do {
                try await Task.sleep(for: Self.firstSyncPatience)
                self.hasWaitedForSync = true
            } catch { }
        }
        .onChange(of: self.syncEngine?.isFetchingChanges ?? false) { wasFetching, isFetching in
            if wasFetching, !isFetching {
                self.hasWaitedForSync = true
            }
        }
        .onChange(of: self.scenePhase) { _, phase in
            // Lowering the wrist only dims the app; leaving it is what makes the next time an opening.
            if phase == .background {
                self.isRingDrawn = false
            }
        }
        .onChange(of: self.forecast, initial: true) {
            self.handOver(self.forecast)
        }
    }

    private var isWaitingForSync: Bool {
        guard let syncEngine = self.syncEngine, syncEngine.isRunning else {
            return false
        }

        return syncEngine.isFetchingChanges || !self.hasWaitedForSync
    }

    /// Follows the language that has words, then reads its list; a newer request replaces this one without an error.
    private func load() async {
        do {
            try await self.vocabulary.selectLanguageWithWords()
            let language = try await self.vocabulary.settings().selectedLanguage
            try await self.$response.load(WatchWordsRequest(language: language, stage: self.stage), animation: .default)
        } catch is CancellationError {
            return
        } catch {
            self.error = error
        }
    }

    /// The complication reads the forecast from the app group's file; it has no database of its own.
    private func handOver(_ forecast: DueForecast) {
        guard !forecast.points.isEmpty else {
            return
        }

        do {
            try DueForecastStore().save(forecast)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            Logger(subsystem: "com.ertembiyik.WordCache", category: "watch")
                .error("Couldn't hand the forecast to the complication: \(error, privacy: .public)")
        }
    }

}

/// The list is read again when the language or the filter changes, and when the first words arrive from iCloud.
private struct WordsTrigger: Hashable {
    let language: Locale.Language?
    let stage: Stage?
    let hasWords: Bool
}
