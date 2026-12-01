import ComponentKit
import SwiftUI
import WordModelKit

/// Seven round toggles, one per weekday, in the order the person's calendar starts its week.
struct WeekdayPicker: View {

    @Binding var weekdays: Weekdays

    private let calendar = Calendar.current

    var body: some View {
        HStack {
            ForEach(self.orderedWeekdays, id: \.self) { weekday in
                let isOn = self.weekdays.contains(weekday: weekday)
                Button {
                    self.toggle(weekday)
                } label: {
                    Text(self.calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(isOn ? Color(uiColor: .systemBackground) : .primary)
                        .background(isOn ? Color.primary : Color(uiColor: .tertiarySystemFill), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(self.calendar.standaloneWeekdaySymbols[weekday - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    private var orderedWeekdays: [Int] {
        (0..<7).map { (self.calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// The last day can't be turned off: turning reminders off is the toggle's job.
    private func toggle(_ weekday: Int) {
        let day = Weekdays(weekday: weekday)
        guard !(self.weekdays == day) else {
            Haptics.warning()
            return
        }

        self.weekdays.formSymmetricDifference(day)
    }

}
