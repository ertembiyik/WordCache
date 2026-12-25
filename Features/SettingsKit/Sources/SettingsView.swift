import ComponentKit
import ExamplesKit
import FactoryKit
import LearningKit
import OSLog
import RemindersKit
import SQLiteData
import StoreKit
public import SwiftUI
import TipJarKit
import WordModelKit

public struct SettingsView<StatisticsPage: View, ArchivedPage: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    #if os(iOS)
    @Fetch private var archivedCount = 0
    #endif

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    #if os(iOS)
    @State private var appIcon = AppIcon.current
    #endif

    @State private var isPreparingFeedback = false

    @State private var isLoadingTips = false

    @State private var tips: TipChoices?

    /// For the rest of this visit to Settings.
    @State private var hasTipped = false

    @State private var isShowingTipsFailure = false

    @State private var feedbackLog: FeedbackLog?

    @State private var isShowingNoMail = false

    @State private var isShowingFeedbackFailure = false

    @Environment(\.dismiss) private var dismiss

    @Environment(\.requestReview) private var requestReview

    @Environment(\.openURL) private var openURL

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.tipJarManager) private var tipJar

    @Injected(\Container.cloudSync) private var cloudSync

    private let statisticsPage: () -> StatisticsPage

    private let archivedPage: () -> ArchivedPage

    public init(@ViewBuilder statisticsPage: @escaping () -> StatisticsPage,
                @ViewBuilder archivedPage: @escaping () -> ArchivedPage) {
        self.statisticsPage = statisticsPage
        self.archivedPage = archivedPage
    }

    #if os(iOS)
    public var body: some View {
        NavigationStack {
            SettingsForm {
                self.sections
            }
            .softEdges()
            .navigationTitle(SettingsKitStrings.Settings.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) {
                        self.dismiss()
                    }
                }
            }
            .navigationDestination(for: SettingsDestination.self) { destination in
                switch destination {
                case .statistics:
                    self.statisticsPage()

                case .archived:
                    self.archivedPage()

                case .reminders:
                    ReminderSettingsView()

                case .appearance:
                    AppearanceSettingsView(appIcon: self.$appIcon)
                }
            }
            .task(id: self.settings?.selectedLanguage) {
                guard let language = self.settings?.selectedLanguage else {
                    return
                }
                do {
                    try await self.$archivedCount.load(ArchivedCountRequest(language: language))
                } catch {
                    Logger.settings.notice("Couldn't count archived words: \(error, privacy: .public)")
                }
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .sheet(item: self.$feedbackLog) { log in
                FeedbackMailComposer(log: log) {
                    self.isShowingFeedbackFailure = true
                }
                .ignoresSafeArea()
            }
            .modifier(self.dialogs)
        }
    }
    #else
    public var body: some View {
        TabView {
            Tab(SettingsKitStrings.Settings.general, systemImage: "gearshape") {
                SettingsForm {
                    self.sections
                }
                .buttonStyle(.plain)
            }

            Tab(SettingsKitStrings.Settings.reminders, systemImage: "bell.badge") {
                ReminderSettingsView()
            }

            Tab(SettingsKitStrings.Appearance.title, systemImage: "circle.lefthalf.filled") {
                AppearanceSettingsView()
            }

            Tab(SettingsKitStrings.Mcp.title, systemImage: "point.3.connected.trianglepath.dotted") {
                MCPSettingsView()
            }
        }
        .scenePadding(.bottom)
        .frame(width: 540)
        .frame(minHeight: 420)
        .task {
            self.languages = await SupportedLanguages.load()
        }
        .modifier(self.dialogs)
    }
    #endif

    /// The alerts and the tip sheet, the same on both platforms.
    private var dialogs: some ViewModifier {
        SettingsDialogs(
            error: self.$error,
            isShowingNoMail: self.$isShowingNoMail,
            tips: self.$tips,
            hasTipped: self.$hasTipped,
            isShowingTipsFailure: self.$isShowingTipsFailure,
            isShowingFeedbackFailure: self.$isShowingFeedbackFailure,
        )
    }

    @ViewBuilder
    private var sections: some View {
        #if os(iOS)
        Section {
            NavigationLink(value: SettingsDestination.statistics) {
                Label(SettingsKitStrings.Settings.statistics, tile: "chart.bar.fill", color: .systemGreen)
            }

            NavigationLink(value: SettingsDestination.archived) {
                LabeledContent {
                    if self.archivedCount > 0 {
                        Text(self.archivedCount, format: .number)
                    }
                } label: {
                    Label(SettingsKitStrings.Settings.archived, tile: "archivebox.fill", color: .systemIndigo)
                }
            }
        }
        #endif
        if let settings {
            self.languageSection(settings)
            self.practiceSection(settings)
            self.librarySection(settings)
        }
        self.appSection
        self.linksSection
    }

    private func languageSection(_ settings: AppSettings) -> some View {
        Section {
            LanguagePicker(languages: self.languages, selection: self.binding(settings, \.selectedLanguage)) {
                Label(SettingsKitStrings.Settings.learningLanguage, tile: "globe", color: .systemIndigo)
            }
            .pickerStyle(.menu)

            LanguagePicker(languages: self.languages, selection: self.binding(settings, \.translationLanguage)) {
                Label(SettingsKitStrings.Settings.translateInto, tile: "character.bubble.fill", color: .systemBlue)
            }
            .pickerStyle(.menu)
        }
    }

    private func practiceSection(_ settings: AppSettings) -> some View {
        Section {
            StepperRow(
                title: SettingsKitStrings.Settings.newWordsPerDay,
                tile: "sparkles",
                color: .systemOrange,
                value: self.binding(settings, \.newWordsPerDay),
                range: AppSettings.newWordsPerDayRange,
            )

            StepperRow(
                title: SettingsKitStrings.Settings.cardsPerSession,
                tile: "rectangle.stack.fill",
                color: .systemIndigo,
                value: self.binding(settings, \.cardsPerSession),
                range: AppSettings.cardsPerSessionRange,
            )

            #if os(iOS)
            NavigationLink(value: SettingsDestination.reminders) {
                LabeledContent {
                    Text(settings.remindersEnabled
                        ? ReminderTime.formatted(minute: settings.reminderMinute)
                        : SettingsKitStrings.Settings.off)
                } label: {
                    Label(SettingsKitStrings.Settings.reminders, tile: "bell.badge.fill", color: .systemRed)
                }
            }
            #endif
        }
    }

    private func librarySection(_ settings: AppSettings) -> some View {
        Section {
            if ExampleQueue.isAvailable {
                Toggle(isOn: self.binding(settings, \.exampleSentencesEnabled)) {
                    Label {
                        #if os(macOS)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(SettingsKitStrings.Settings.exampleSentences)
                            Text(SettingsKitStrings.Settings.generated)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        #else
                        Text(SettingsKitStrings.Settings.exampleSentences)
                        Text(SettingsKitStrings.Settings.generated)
                        #endif
                    } icon: {
                        SettingsIcon.appleIntelligence
                    }
                }
            }

            if self.cloudSync.isAvailable {
                Toggle(isOn: self.cloudSyncBinding(settings)) {
                    Label(SettingsKitStrings.Settings.iCloudSync, tileArtwork: SettingsKitAsset.iCloud.swiftUIImage)
                }
            }
        } footer: {
            if self.cloudSync.isAvailable {
                Text(SettingsKitStrings.Settings.iCloudSyncFooter)
            }
        }
    }

    private var appSection: some View {
        Section {
            #if os(iOS)
            NavigationLink(value: SettingsDestination.appearance) {
                Label(SettingsKitStrings.Appearance.title, tile: "circle.lefthalf.filled", color: .systemGray)
            }
            #endif

            Button {
                self.replayIntroduction()
            } label: {
                Label(SettingsKitStrings.Settings.replayIntroduction, tile: "hand.wave.fill", color: .systemTeal)
            }
        }
        .tint(.primary)
    }

    private var linksSection: some View {
        Section {
            if self.tipJar.isAvailable() {
                Button {
                    self.openSupport()
                } label: {
                    self.busy(
                        Label(SettingsKitStrings.Support.title, tile: "heart.fill", color: .systemPink),
                        isBusy: self.isLoadingTips,
                    )
                }
                .disabled(self.isLoadingTips)
            }

            Button {
                self.sendFeedback()
            } label: {
                self.busy(
                    Label(SettingsKitStrings.Settings.feedback, tileArtwork: SettingsKitAsset.mailIcon.swiftUIImage),
                    isBusy: self.isPreparingFeedback,
                )
            }
            .disabled(self.isPreparingFeedback)

            Button {
                self.requestReview()
            } label: {
                self.outward(Label(SettingsKitStrings.Settings.rate, tile: "star.fill", color: .systemYellow))
            }

            Button {
                self.openURL(AppLinks.repository)
            } label: {
                self.outward(Label(
                    SettingsKitStrings.Settings.github,
                    tileGlyph: SettingsKitAsset.githubGlyph.image,
                    color: .black,
                ))
            }
        } footer: {
            if self.hasTipped {
                Text(SettingsKitStrings.Support.thanks)
            }
            VStack(spacing: 4) {
                Text(Self.links)
                Text(SettingsKitStrings.Settings.version(Bundle.main.marketingVersion, Bundle.main.buildNumber))
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
        }
        .tint(.primary)
    }

    /// A row that is working on its tap shows a spinner at its end: reading the log or the tips takes a moment.
    private func busy(_ label: some View, isBusy: Bool) -> some View {
        HStack {
            label
            Spacer(minLength: 12)
            if isBusy {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .contentShape(.rect)
    }

    /// A row that leaves the app says so with an arrow.
    private func outward(_ label: some View) -> some View {
        HStack {
            label
            Spacer(minLength: 12)
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }

    private static var links: AttributedString {
        var privacy = AttributedString(SettingsKitStrings.Settings.privacyPolicy)
        privacy.link = AppLinks.privacyPolicy
        return privacy
    }

    /// The tips come from the store, so the sheet opens once they're here.
    private func openSupport() {
        self.isLoadingTips = true
        Task {
            defer {
                self.isLoadingTips = false
            }
            do {
                let tips = try await self.tipJar.tips()
                guard !tips.isEmpty else {
                    self.isShowingTipsFailure = true
                    return
                }

                self.tips = TipChoices(tips: tips)
            } catch {
                Logger.settings.notice("Tips didn't load: \(error, privacy: .public)")
                self.isShowingTipsFailure = true
            }
        }
    }

    /// Mail's own sheet with the log attached; without a Mail account, another mail app; without one, the address.
    /// A Mac opens a message in its mail app instead, with the same log.
    private func sendFeedback() {
        #if os(iOS)
        guard FeedbackMail.canCompose else {
            Task {
                if await FeedbackMail.openMailto() {
                    return
                }

                self.isShowingNoMail = true
            }
            return
        }

        self.isPreparingFeedback = true
        Task {
            self.feedbackLog = FeedbackLog(data: await FeedbackMail.runLog())
            self.isPreparingFeedback = false
        }
        #else
        self.isPreparingFeedback = true
        Task {
            let log = await FeedbackMail.runLog()
            self.isPreparingFeedback = false
            if FeedbackMail.compose(log: log) {
                return
            }
            if await FeedbackMail.openMailto() {
                return
            }

            self.isShowingNoMail = true
        }
        #endif
    }

    /// The app shows the introduction whenever it hasn't been seen, in place of the tabs and this sheet.
    private func replayIntroduction() {
        do {
            try self.vocabulary.updateSettings { $0.hasSeenOnboarding = false }
        } catch {
            self.error = error
        }
    }

    private func cloudSyncBinding(_ settings: AppSettings) -> Binding<Bool> {
        Binding {
            settings.iCloudSyncEnabled
        } set: { isEnabled in
            Haptics.selection()
            Task {
                do {
                    try await self.cloudSync.setEnabled(isEnabled)
                } catch {
                    self.error = error
                }
            }
        }
    }

    private func binding<Value: Sendable>(_ settings: AppSettings,
                                          _ keyPath: WritableKeyPath<AppSettings, Value> & Sendable) -> Binding<Value> {
        Binding {
            settings[keyPath: keyPath]
        } set: { value in
            do {
                try self.vocabulary.updateSettings { $0[keyPath: keyPath] = value }
                Haptics.selection()
            } catch {
                self.error = error
            }
        }
    }

}

#if os(macOS)
extension SettingsView where StatisticsPage == EmptyView, ArchivedPage == EmptyView {

    /// The Mac's Settings window; statistics and archived words have their own place in the main window.
    public init() {
        self.init {
            EmptyView()
        } archivedPage: {
            EmptyView()
        }
    }

}
#endif

extension SettingsIcon {

    fileprivate static var appleIntelligence: Self {
        let midnight = Color(red: 0.12, green: 0.16, blue: 0.24)
        return Self("apple.intelligence", onWhite: AngularGradient(
            colors: [
                midnight,
                Color(red: 0.26, green: 0.31, blue: 0.41),
                Color(red: 0.45, green: 0.57, blue: 0.68),
                Color(red: 0.71, green: 0.71, blue: 0.56),
                Color(red: 0.65, green: 0.55, blue: 0.50),
                Color(red: 0.33, green: 0.31, blue: 0.36),
                midnight,
                midnight,
                midnight,
            ],
            center: .center,
            startAngle: .degrees(-45),
            endAngle: .degrees(315),
        ))
    }

}

enum SettingsDestination: Hashable {
    case statistics
    case archived
    case reminders
    case appearance
}

#if os(iOS)
private struct ArchivedCountRequest: FetchKeyRequest, Hashable {
    let language: Locale.Language

    func fetch(_ db: Database) throws -> Int {
        try Word.where { $0.sourceLanguage.eq(self.language) && $0.isArchived.eq(true) }.fetchCount(db)
    }
}
#endif

/// The tips one opening of the Support sheet offers.
struct TipChoices: Identifiable {

    let id = UUID()

    let tips: [Tip]

}

extension Logger {

    static let settings = Logger(subsystem: "com.ertembiyik.WordCache", category: "settings")

}
