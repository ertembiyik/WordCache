import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import StoreKit
public import SwiftUI
import WordModelKit

/// Settings: short groups of rows with app-icon tiles and no headers (yours, learning, the app), then the links and version.
/// The statistics page comes from the app, since features don't import each other.
public struct SettingsView<StatisticsPage: View>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    @State private var appIcon = AppIcon.current

    @State private var isPreparingFeedback = false

    @State private var feedbackLog: FeedbackLog?

    @State private var isShowingNoMail = false

    @State private var isShowingFeedbackFailure = false

    @Environment(\.dismiss) private var dismiss

    @Environment(\.requestReview) private var requestReview

    @Environment(\.openURL) private var openURL

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.cloudSync) private var cloudSync

    private let statisticsPage: () -> StatisticsPage

    public init(@ViewBuilder statisticsPage: @escaping () -> StatisticsPage) {
        self.statisticsPage = statisticsPage
    }

    public var body: some View {
        NavigationStack {
            List {
                self.yoursSection
                if let settings {
                    self.learningSection(settings)
                }
                self.appSection
                self.linksSection
            }
            .softEdges()
            .navigationTitle(SettingsKitStrings.Settings.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .close) {
                        self.dismiss()
                    }
                }
            }
            .navigationDestination(for: SettingsDestination.self) { destination in
                switch destination {
                case .statistics:
                    self.statisticsPage()

                case .reminders:
                    ReminderSettingsView()

                case .appearance:
                    AppearanceSettingsView(appIcon: self.$appIcon)
                }
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .errorAlert(self.$error)
            .sheet(item: self.$feedbackLog) { log in
                FeedbackMailComposer(log: log) {
                    self.isShowingFeedbackFailure = true
                }
                .ignoresSafeArea()
            }
            .alert(SettingsKitStrings.Feedback.NoMail.title, isPresented: self.$isShowingNoMail) {
                Button(SettingsKitStrings.Feedback.NoMail.copy) {
                    UIPasteboard.general.string = FeedbackMail.address
                }
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            } message: {
                Text(SettingsKitStrings.Feedback.NoMail.message(FeedbackMail.address))
            }
            .alert(SettingsKitStrings.Feedback.failed, isPresented: self.$isShowingFeedbackFailure) {
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            }
        }
    }

    private var yoursSection: some View {
        Section {
            NavigationLink(value: SettingsDestination.statistics) {
                Label(SettingsKitStrings.Settings.statistics, tile: "chart.bar.fill", color: .systemGreen)
            }

            if self.cloudSync.isAvailable, let settings {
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

    private func learningSection(_ settings: AppSettings) -> some View {
        Section {
            LanguagePicker(languages: self.languages, selection: self.binding(settings, \.translationLanguage)) {
                Label(SettingsKitStrings.Settings.translateInto, tile: "character.bubble.fill", color: .systemBlue)
            }
            .pickerStyle(.menu)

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

            NavigationLink(value: SettingsDestination.reminders) {
                LabeledContent {
                    Text(settings.remindersEnabled
                        ? ReminderTime.formatted(minute: settings.reminderMinute)
                        : SettingsKitStrings.Settings.off)
                } label: {
                    Label(SettingsKitStrings.Settings.reminders, tile: "bell.badge.fill", color: .systemRed)
                }
            }
        }
    }

    private var appSection: some View {
        Section {
            NavigationLink(value: SettingsDestination.appearance) {
                Label(SettingsKitStrings.Appearance.title, tile: "circle.lefthalf.filled", color: .systemGray)
            }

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
            Button {
                self.sendFeedback()
            } label: {
                Label(SettingsKitStrings.Settings.feedback, tileArtwork: SettingsKitAsset.mailIcon.swiftUIImage)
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
                self.outward(Label(SettingsKitStrings.Settings.github, tileArtwork: Self.githubTile))
            }
        } footer: {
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
    }

    private static var githubTile: Image {
        Image(uiImage: UIImage.tile(glyph: SettingsKitAsset.githubGlyph.image, fill: .color(.black)))
    }

    private static var links: AttributedString {
        var privacy = AttributedString(SettingsKitStrings.Settings.privacyPolicy)
        privacy.link = AppLinks.privacyPolicy
        return privacy
    }

    /// Mail's own sheet with the log attached; without a Mail account, another mail app; without one, the address.
    private func sendFeedback() {
        guard FeedbackMail.canCompose else {
            Task {
                if let url = FeedbackMail.mailtoURL, await UIApplication.shared.open(url) {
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

enum SettingsDestination: Hashable {
    case statistics
    case reminders
    case appearance
}
