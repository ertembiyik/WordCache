import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import SwiftUI
import WordModelKit

/// Daily review reminder: on or off, the time, and the days. Reminders skip days with nothing to review.
struct ReminderSettingsView: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var permission: Reminders.Permission?

    @State private var error: any Error?

    @Environment(\.scenePhase) private var scenePhase

    @Environment(\.openURL) private var openURL

    @Injected(\Container.vocabulary) private var vocabulary

    @Injected(\Container.reminders) private var reminders

    var body: some View {
        SettingsForm {
            if let settings {
                self.permissionSection

                Section {
                    Toggle(SettingsKitStrings.Reminders.dailyReminder, isOn: Binding {
                        settings.remindersEnabled
                    } set: { isOn in
                        self.setRemindersEnabled(isOn)
                    })

                    if settings.remindersEnabled {
                        DatePicker(
                            SettingsKitStrings.Reminders.time,
                            selection: Binding {
                                ReminderTime.date(minute: settings.reminderMinute)
                            } set: { date in
                                let minute = ReminderTime.minute(of: date)
                                self.update { $0.reminderMinute = minute }
                            },
                            displayedComponents: .hourAndMinute,
                        )

                        WeekdayPicker(weekdays: Binding {
                            settings.reminderWeekdays
                        } set: { weekdays in
                            self.update { $0.reminderWeekdays = weekdays }
                        })
                    }
                } footer: {
                    Text(SettingsKitStrings.Reminders.footer)
                }
                .disabled(self.permission == .denied)
            }
        }
        .softEdges()
        .navigationTitle(SettingsKitStrings.Settings.reminders)
        .inlineNavigationTitle()
        .animation(.default, value: self.settings?.remindersEnabled)
        .task(id: self.scenePhase) {
            guard self.scenePhase == .active else {
                return
            }

            self.permission = await self.reminders.permission()
        }
        .errorAlert(self.$error)
    }

    @ViewBuilder
    private var permissionSection: some View {
        if self.permission == .denied {
            Section {
                Button(SettingsKitStrings.Reminders.openSettings) {
                    guard let url = Self.notificationSettingsURL else {
                        return
                    }

                    self.openURL(url)
                }
            } footer: {
                Text(SettingsKitStrings.Reminders.deniedFooter)
            }
        }
    }

    /// The app's own notification settings on iOS; the Notifications pane of System Settings on a Mac.
    private static var notificationSettingsURL: URL? {
        #if os(iOS)
        URL(string: UIApplication.openNotificationSettingsURLString)
        #else
        URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")
        #endif
    }

    private func setRemindersEnabled(_ isOn: Bool) {
        Task {
            if isOn, self.permission != .allowed {
                self.permission = await self.reminders.requestPermission()
                guard self.permission == .allowed else {
                    return
                }
            }

            self.update { $0.remindersEnabled = isOn }
        }
    }

    private func update(_ change: @escaping @Sendable (inout AppSettings) -> Void) {
        do {
            try self.vocabulary.updateSettings(change)
            Haptics.selection()
        } catch {
            self.error = error
            return
        }

        Task {
            await self.reminders.reschedule()
        }
    }

}
