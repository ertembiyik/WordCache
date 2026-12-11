import ComponentKit
import SwiftUI

/// A settings row with its tile and title on the left, the number and a stepper on the right.
struct StepperRow: View {

    let title: String

    let tile: String

    let color: PlatformColor

    @Binding var value: Int

    let range: ClosedRange<Int>

    var body: some View {
        LabeledContent {
            HStack(spacing: 12) {
                Text(self.value, format: .number)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Stepper(self.title, value: self.$value, in: self.range, step: 5)
                    .labelsHidden()
            }
        } label: {
            Label(self.title, tile: self.tile, color: self.color)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(self.value, format: .number))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                self.value = min(self.value + 5, self.range.upperBound)
            case .decrement:
                self.value = max(self.value - 5, self.range.lowerBound)
            @unknown default:
                break
            }
        }
    }

}
