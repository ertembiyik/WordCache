import DueForecastKit
import FactoryKit
import LearningKit
import OSLog
import SQLiteData
public import SwiftUI
import WidgetKit
import WordModelKit

/// The Watch app: two pages to swipe between, the words and the game. Until iCloud brings the first words there is only
/// the empty screen.
public struct WatchLearnView: View {

    private enum Tab: Hashable {
        case words
        case game
    }

    /// How long a first launch waits for iCloud to start bringing words before saying there are none.
    private static let firstSyncPatience = Duration.seconds(15)

    @FetchAll(
        Word.where { !$0.isArchived }
            .group(by: \.sourceLanguage)
            .select(\.sourceLanguage)
    ) private var languages: [Locale.Language]

    @Fetch(DueForecastRequest()) private var forecast = DueForecast()

    @State private var tab = Tab.words

    /// False until iCloud has answered once, or has been given long enough to.
    @State private var hasWaitedForSync = false

    @Injected(\Container.syncEngine) private var syncEngine

    public init() { }

    public var body: some View {
        Group {
            if self.languages.isEmpty {
                WatchWordsEmptyView(isLoading: self.isWaitingForSync)
            } else {
                TabView(selection: self.$tab) {
                    WatchWordsView(languages: self.languages)
                        .tag(Tab.words)
                    WatchSessionView(isSelected: self.tab == .game)
                        .tag(Tab.game)
                }
            }
        }
        .fontDesign(.rounded)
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
    }

    private var isWaitingForSync: Bool {
        guard let syncEngine = self.syncEngine, syncEngine.isRunning else {
            return false
        }

        return syncEngine.isFetchingChanges || !self.hasWaitedForSync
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
