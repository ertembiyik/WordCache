import ComponentKit
import RemindersKit
import SwiftUI

/// When the daily reminder comes: in the morning, in the evening, at a time of the person's own, or never.
struct RemindPage: View {

    private enum Choice: CaseIterable {
        case morning
        case evening
        case custom
        case never
    }

    private let onStart: (Int?) -> Void

    @State private var choice: Choice

    @State private var customTime: Date

    @Environment(\.colorScheme) private var colorScheme

    /// `minute` is the reminder time saved now, so replaying the introduction opens on it.
    init(minute: Int, onStart: @escaping (Int?) -> Void) {
        self.onStart = onStart
        self._customTime = State(initialValue: ReminderTime.date(minute: minute))
        let choice: Choice =
            switch minute {
            case ReminderTime.morning:
                .morning
            case ReminderTime.evening:
                .evening
            default:
                .custom
            }
        self._choice = State(initialValue: choice)
    }

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Remind.title,
            subtitle: OnboardingKitStrings.Onboarding.Remind.subtitle,
            subtitleLines: 2,
        ) {
            VStack(spacing: 10) {
                ForEach(Choice.allCases, id: \.self) { choice in
                    self.tile(choice)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 28)
        } footer: {
            Button(OnboardingKitStrings.Onboarding.start) {
                self.onStart(self.minute)
            }
            .buttonStyle(.primary)
        }
    }

    /// Nil for no reminders.
    private var minute: Int? {
        switch self.choice {
        case .morning:
            ReminderTime.morning
        case .evening:
            ReminderTime.evening
        case .custom:
            ReminderTime.minute(of: self.customTime)
        case .never:
            nil
        }
    }

    /// A tile like the Words tab's All: filled when selected, tinted otherwise.
    private func tile(_ choice: Choice) -> some View {
        let isSelected = self.choice == choice
        return HStack(spacing: 8) {
            Text(Self.title(of: choice))
                .font(.system(.title3, design: .rounded, weight: .semibold))

            switch choice {
            case .morning:
                self.time(ReminderTime.morning)

            case .evening:
                self.time(ReminderTime.evening)

            case .custom:
                if isSelected {
                    DatePicker(
                        Self.title(of: choice),
                        selection: self.$customTime,
                        displayedComponents: .hourAndMinute,
                    )
                    .labelsHidden()
                    // On the filled tile the picker is drawn for the opposite appearance.
                    .environment(\.colorScheme, self.colorScheme == .dark ? .light : .dark)
                    .transition(.blurReplace)
                }

            case .never:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 64)
        .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : .primary)
        .background(isSelected ? Color.primary : Color.primary.opacity(0.06), in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
        .onTapGesture {
            guard !isSelected else {
                return
            }

            Haptics.selection()
            self.choice = choice
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .animation(.snappy(duration: 0.2), value: self.choice)
    }

    private func time(_ minute: Int) -> some View {
        Text(ReminderTime.formatted(minute: minute))
            .font(.system(.title3, design: .rounded, weight: .regular).monospacedDigit())
            .opacity(0.6)
    }

    private static func title(of choice: Choice) -> String {
        switch choice {
        case .morning:
            OnboardingKitStrings.Onboarding.Remind.morning
        case .evening:
            OnboardingKitStrings.Onboarding.Remind.evening
        case .custom:
            OnboardingKitStrings.Onboarding.Remind.custom
        case .never:
            OnboardingKitStrings.Onboarding.Remind.never
        }
    }

}
