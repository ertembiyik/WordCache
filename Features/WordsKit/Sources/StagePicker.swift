import ComponentKit
import SwiftUI
import WordModelKit

/// New · Learning · Mastered with their counts; a selected stage filters the list, tapping it again shows all.
struct StagePicker: View {

    let counts: [Stage: Int]

    @Binding var selection: Stage?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Stage.allCases, id: \.self) { stage in
                let isSelected = self.selection == stage
                CountTile(count: self.counts[stage] ?? 0, title: stage.title, color: stage.color, isSelected: isSelected) {
                    withAnimation(.snappy) {
                        self.selection = isSelected ? nil : stage
                    }
                }
            }
        }
    }

}
