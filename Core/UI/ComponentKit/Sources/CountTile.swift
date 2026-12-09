public import SwiftUI

/// A count over its name on a tinted tile that fills with the colour when selected: the stage filter and the statistics use it.
public struct CountTile: View {

    private let count: Int

    private let title: String

    private let color: Color

    private let isSelected: Bool

    private let action: () -> Void

    public init(count: Int, title: String, color: Color, isSelected: Bool, action: @escaping () -> Void) {
        self.count = count
        self.title = title
        self.color = color
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: self.action) {
            VStack(spacing: 2) {
                Text(self.count, format: .number)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .contentTransition(.numericText())
                Text(self.title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 4)
            .foregroundStyle(self.isSelected ? Color(uiColor: .systemBackground) : self.color)
            .background(self.isSelected ? self.color : self.color.opacity(0.12), in: .rect(cornerRadius: 14))
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(self.isSelected ? .isSelected : [])
    }

}
