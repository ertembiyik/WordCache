import SwiftUI
import WordModelKit

/// A wide All over New · Learning · Mastered with their counts, as on iPhone: a tap shows that stage's words; All, or a
/// second tap, all of them.
/// Each is its glyph over its count: three words side by side don't fit a watch in any language.
struct WatchStageFilter: View {

    let counts: [Stage: Int]

    @Binding var selection: Stage?

    var body: some View {
        VStack(spacing: 4) {
            self.all
            self.stages
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 2))
    }

    private var stages: some View {
        HStack(spacing: 4) {
            ForEach(Stage.allCases, id: \.self) { stage in
                let isSelected = self.selection == stage
                Button {
                    self.selection = isSelected ? nil : stage
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: stage.symbolName)
                            .font(.footnote.weight(.semibold))
                        Text(self.counts[stage] ?? 0, format: .number)
                            .font(.headline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .tile(color: stage.color, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(stage.title)
                .accessibilityValue(Text(self.counts[stage] ?? 0, format: .number))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var all: some View {
        let isSelected = self.selection == nil
        return Button {
            self.selection = nil
        } label: {
            HStack(spacing: 6) {
                Text(WatchLearnKitStrings.Words.all)
                    .lineLimit(1)
                Text(self.counts.values.reduce(0, +), format: .number)
                    .fontWeight(.bold)
            }
            .font(.footnote.weight(.medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .tile(color: .primary, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

}

extension View {

    /// The iPhone count tile's look: tinted, and filled with the colour when selected, its content in the background's.
    fileprivate func tile(color: Color, isSelected: Bool) -> some View {
        self
            .foregroundStyle(isSelected ? Color.black : color)
            .background(isSelected ? color : color.opacity(0.12), in: .rect(cornerRadius: 10))
            .contentShape(.rect(cornerRadius: 10))
    }

}
