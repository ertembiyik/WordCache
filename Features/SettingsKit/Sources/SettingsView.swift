import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import StoreKit
public import SwiftUI
import WordModelKit

/// Settings, laid out like the system's: grouped rows with app-icon tiles.
public struct SettingsView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var languages = [Locale.Language]()

    @State private var error: any Error?

    @Environment(\.dismiss) private var dismiss

    @Environment(\.requestReview) private var requestReview

    @Environment(\.openURL) private var openURL

    @Injected(\Container.vocabulary) private var vocabulary

    public init() { }

    public var body: some View {
        NavigationStack {
            List {
                if let settings {
                    self.learningSection(settings)
                    self.practiceSection(settings)
                }
                self.aboutSection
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
                case .reminders:
                    ReminderSettingsView()
                }
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .errorAlert(self.$error)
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
        } header: {
            Text(SettingsKitStrings.Settings.Learning.header)
        }
    }

    private func practiceSection(_ settings: AppSettings) -> some View {
        Section {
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

    private var aboutSection: some View {
        Section {
            Button {
                self.replayIntroduction()
            } label: {
                Label(SettingsKitStrings.Settings.replayIntroduction, tile: "hand.wave.fill", color: .systemTeal)
            }

            Button {
                self.requestReview()
            } label: {
                Label(SettingsKitStrings.Settings.rate, tile: "star.fill", color: .systemYellow)
            }

            ExternalLinkRow(
                title: SettingsKitStrings.Settings.sourceCode,
                systemName: "chevron.left.forwardslash.chevron.right",
                color: .systemGray,
                url: AppLinks.repository,
            )

            ExternalLinkRow(
                title: SettingsKitStrings.Settings.privacyPolicy,
                systemName: "hand.raised.fill",
                color: .systemBlue,
                url: AppLinks.privacyPolicy,
            )
        } footer: {
            Text(SettingsKitStrings.Settings.version(Bundle.main.marketingVersion, Bundle.main.buildNumber))
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
        }
        .tint(.primary)
    }

    /// The app shows the introduction whenever it hasn't been seen, in place of the tabs and this sheet.
    private func replayIntroduction() {
        do {
            try self.vocabulary.updateSettings { $0.hasSeenOnboarding = false }
        } catch {
            self.error = error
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
    case reminders
}
