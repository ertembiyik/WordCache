import ComponentKit
import RemindersKit
import SwiftUI

/// When the daily reminder comes: in the morning, in the evening, or at a time of the person's own.
struct RemindPage: View {

    private enum Choice: CaseIterable {
        case morning
        case evening
        case custom
    }

    private let onStart: (Int) -> Void

    @State private var choice: Choice

    @State private var customTime: Date

    /// `minute` is the reminder time saved now, so replaying the introduction opens on it.
    init(minute: Int, onStart: @escaping (Int) -> Void) {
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
            VStack(spacing: 0) {
                ForEach(Choice.allCases, id: \.self) { choice in
                    self.row(choice)
                    DashedDivider()
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
        } footer: {
            Button(OnboardingKitStrings.Onboarding.start) {
                self.onStart(self.minute)
            }
            .buttonStyle(.primary)
        }
    }

    private var minute: Int {
        switch self.choice {
        case .morning:
            ReminderTime.morning
        case .evening:
            ReminderTime.evening
        case .custom:
            ReminderTime.minute(of: self.customTime)
        }
    }

    private func row(_ choice: Choice) -> some View {
        HStack(spacing: 14) {
            Button {
                Haptics.selection()
                self.choice = choice
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: self.choice == choice ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(self.choice == choice ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                        .contentTransition(.symbolEffect(.replace))

                    Text(Self.title(of: choice))
                        .font(.system(.title3, design: .rounded, weight: .semibold))

                    Spacer(minLength: 12)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(self.choice == choice ? .isSelected : [])

            switch choice {
            case .morning:
                self.time(ReminderTime.morning)
            case .evening:
                self.time(ReminderTime.evening)
            case .custom:
                DatePicker(
                    Self.title(of: choice),
                    selection: self.$customTime,
                    displayedComponents: .hourAndMinute,
                )
                .labelsHidden()
                .opacity(self.choice == .custom ? 1 : 0)
                .accessibilityHidden(self.choice != .custom)
            }
        }
        .frame(minHeight: 60)
        .animation(.snappy(duration: 0.2), value: self.choice)
    }

    private func time(_ minute: Int) -> some View {
        Text(ReminderTime.formatted(minute: minute))
            .font(.body.monospacedDigit())
            .foregroundStyle(.secondary)
    }

    private static func title(of choice: Choice) -> String {
        switch choice {
        case .morning:
            OnboardingKitStrings.Onboarding.Remind.morning
        case .evening:
            OnboardingKitStrings.Onboarding.Remind.evening
        case .custom:
            OnboardingKitStrings.Onboarding.Remind.custom
        }
    }

}
