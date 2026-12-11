#if os(iOS)
import ComponentKit
import SwiftUI
import WordModelKit

/// A wide All over New · Learning · Mastered with their counts: one of the four is always selected. A stage filters the
/// list; All, or the selected stage again, shows every word.
struct StagePicker: View {

    let counts: [Stage: Int]

    @Binding var selection: Stage?

    var body: some View {
        VStack(spacing: 8) {
            CountTile(
                count: self.counts.values.reduce(0, +),
                title: WordsKitStrings.Words.all,
                color: .primary,
                isSelected: self.selection == nil,
                isWide: true,
            ) {
                self.select(nil)
            }

            HStack(spacing: 8) {
                ForEach(Stage.allCases, id: \.self) { stage in
                    let isSelected = self.selection == stage
                    CountTile(count: self.counts[stage] ?? 0, title: stage.title, color: stage.color, isSelected: isSelected) {
                        self.select(isSelected ? nil : stage)
                    }
                }
            }
        }
    }

    private func select(_ stage: Stage?) {
        withAnimation(.snappy) {
            self.selection = stage
        }
    }

}
#endif
