import SwiftUI
import WordModelKit

/// New · Learning · Mastered with counts; a selected stage filters the list, tapping it again shows all.
struct StagePicker: View {

    let words: [Word]

    @Binding var selection: Stage?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Stage.allCases, id: \.self) { stage in
                let isSelected = self.selection == stage
                Button {
                    withAnimation(.snappy) {
                        self.selection = isSelected ? nil : stage
                    }
                } label: {
                    VStack(spacing: 2) {
                        Text(self.words.count { $0.stage == stage }, format: .number)
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .contentTransition(.numericText())
                        Text(stage.title)
                            .font(.caption.weight(.medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isSelected ? Color(uiColor: .systemBackground) : stage.color)
                    .background(
                        isSelected ? stage.color : Color(uiColor: .secondarySystemGroupedBackground),
                        in: .rect(cornerRadius: 14),
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

}

extension Stage {

    var title: String {
        switch self {
        case .new:
            WordsKitStrings.Stage.new
        case .learning:
            WordsKitStrings.Stage.learning
        case .mastered:
            WordsKitStrings.Stage.mastered
        }
    }

    var color: Color {
        switch self {
        case .new:
            .blue
        case .learning:
            .orange
        case .mastered:
            .green
        }
    }

}
