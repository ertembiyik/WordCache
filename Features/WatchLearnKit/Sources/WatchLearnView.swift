import DueForecastKit
import LearningKit
import OSLog
import SQLiteData
public import SwiftUI
import WidgetKit
import WordModelKit

/// The Watch app's one screen: today's practice for the selected language, as on iPhone, and the language to practise
/// when more than one has words.
public struct WatchLearnView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @FetchAll(
        Word.where { !$0.isArchived }
            .group(by: \.sourceLanguage)
            .select(\.sourceLanguage)
    ) private var languages: [Locale.Language]

    @Fetch(DueForecastRequest()) private var forecast = DueForecast()

    @State private var model = WatchLearnModel()

    @State private var isPickingLanguage = false

    @Environment(\.scenePhase) private var scenePhase

    public init() { }

    public var body: some View {
        NavigationStack {
            self.content
                .toolbar {
                    if self.languages.count > 1, let selected = self.settings?.selectedLanguage {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                self.isPickingLanguage = true
                            } label: {
                                Text(selected.flag)
                            }
                            .accessibilityLabel(WatchLearnKitStrings.Language.title)
                            .accessibilityValue(selected.displayName)
                        }
                    }
                }
        }
        .fontDesign(.rounded)
        .task(id: LoadTrigger(language: self.settings?.selectedLanguage, hasWords: !self.languages.isEmpty)) {
            await self.model.load()
        }
        .onChange(of: self.scenePhase) {
            guard self.scenePhase == .active else {
                return
            }

            self.reloadIfIdle()
        }
        .onChange(of: self.forecast, initial: true) {
            self.handOver(self.forecast)
        }
        .onChange(of: self.forecast) {
            self.reloadIfIdle()
        }
        .sheet(isPresented: self.$isPickingLanguage) {
            WatchLanguagePicker(languages: self.languages, selection: self.settings?.selectedLanguage) { language in
                self.model.select(language)
            }
        }
        .alert(
            WatchLearnKitStrings.Common.error,
            isPresented: Binding { self.model.error != nil } set: { _ in self.model.error = nil },
        ) {
            Button(WatchLearnKitStrings.Common.ok) { }
        } message: {
            Text(self.model.error?.localizedDescription ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch self.model.phase {
        case .loading:
            ProgressView()

        case .caughtUp(let stats):
            WatchCaughtUpView(stats: stats)

        case .session(let session):
            if let card = session.card {
                WatchCardView(card: card, isRevealed: session.isRevealed) {
                    self.model.flip()
                } onGrade: { grade in
                    Task {
                        await self.model.grade(grade)
                    }
                }
            }

        case .summary(let summary):
            WatchSummaryView(summary: summary) {
                Task {
                    await self.model.load()
                }
            }
        }
    }

    /// Words that came due or arrived from iCloud replace "All Caught Up"; a round or its score stays.
    private func reloadIfIdle() {
        guard self.model.isIdle else {
            return
        }

        Task {
            await self.model.load()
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

/// Today's plan is read again when the language changes and when the first words arrive, as iCloud brings them.
private struct LoadTrigger: Hashable {
    let language: Locale.Language?
    let hasWords: Bool
}
