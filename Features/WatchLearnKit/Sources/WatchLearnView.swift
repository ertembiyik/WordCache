import DueForecastKit
import FactoryKit
import LearningKit
import OSLog
import SQLiteData
public import SwiftUI
import WidgetKit
import WordModelKit

/// The Watch app's home: the selected language's words with the stage filter, and Start Training under them.
public struct WatchLearnView: View {

    /// How long a first launch waits for iCloud to start bringing words before saying there are none.
    private static let firstSyncPatience = Duration.seconds(15)

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @FetchAll(
        Word.where { !$0.isArchived }
            .group(by: \.sourceLanguage)
            .select(\.sourceLanguage)
    ) private var languages: [Locale.Language]

    @Fetch private var response = WatchWordsRequest.Value()

    @Fetch(DueForecastRequest()) private var forecast = DueForecast()

    @State private var stage: Stage?

    @State private var isTraining = false

    /// False until iCloud has answered once, or has been given long enough to.
    @State private var hasWaitedForSync = false

    @State private var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.syncEngine) private var syncEngine

    public init() { }

    public var body: some View {
        NavigationStack {
            self.content
                .navigationDestination(isPresented: self.$isTraining) {
                    WatchSessionView()
                }
        }
        .fontDesign(.rounded)
        .task(id: WordsTrigger(language: self.settings?.selectedLanguage, stage: self.stage, hasWords: !self.languages.isEmpty)) {
            await self.load()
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
        .onChange(of: self.forecast, initial: true) {
            self.handOver(self.forecast)
        }
        .alert(
            WatchLearnKitStrings.Common.error,
            isPresented: Binding { self.error != nil } set: { _ in self.error = nil },
        ) {
            Button(WatchLearnKitStrings.Common.ok) { }
        } message: {
            Text(self.error?.localizedDescription ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        if self.languages.isEmpty {
            WatchWordsEmptyView(isLoading: self.isWaitingForSync)
        } else {
            List {
                if self.languages.count > 1 {
                    Picker(WatchLearnKitStrings.Language.title, selection: self.languageBinding) {
                        ForEach(self.sortedLanguages) { language in
                            Text(language.titleWithFlag)
                                .tag(language)
                        }
                    }
                }

                WatchStageFilter(counts: self.response.counts, selection: self.$stage)

                if self.dueCount == 0, let next = self.forecast.nextReview(after: Date()) {
                    Label {
                        Text(WatchLearnKitStrings.Learn.nextReview(next.formatted(.relative(presentation: .named))))
                    } icon: {
                        Image(systemName: "checkmark.seal")
                            .foregroundStyle(Stage.mastered.color)
                    }
                    .font(.footnote)
                }

                ForEach(self.response.words) { word in
                    WatchWordRow(word: word)
                }
            }
            .toolbar {
                if self.dueCount > 0 {
                    ToolbarItem(placement: .bottomBar) {
                        Button(WatchLearnKitStrings.Words.start) {
                            self.isTraining = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }

    /// Words waiting now: reviews due and the new words today still has room for.
    private var dueCount: Int {
        self.forecast.points.first?.count ?? 0
    }

    private var isWaitingForSync: Bool {
        guard let syncEngine = self.syncEngine, syncEngine.isRunning else {
            return false
        }

        return syncEngine.isFetchingChanges || !self.hasWaitedForSync
    }

    private var sortedLanguages: [Locale.Language] {
        self.languages.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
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
