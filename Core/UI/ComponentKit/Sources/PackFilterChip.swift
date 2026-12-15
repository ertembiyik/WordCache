public import SwiftUI

public struct PackFilterChip: View {
    private let title: String
    private let symbol: String?
    private let tint: Color
    private let selected: Bool
    private let action: () -> Void

    public init(_ title: String, symbol: String? = nil, tint: Color = .primary, selected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        Button {
            self.action()
            Haptics.selection()
        } label: {
            HStack(spacing: 7) {
                if let symbol = self.symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(self.selected ? Color.systemBackground : self.tint)
                        .accessibilityHidden(true)
                }
                Text(self.title)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(self.selected ? Color.systemBackground : Color.primary)
            .padding(.horizontal, 15).padding(.vertical, 10)
            .background(self.selected ? Color.primary : Color.secondary.opacity(0.17), in: .capsule)
            .frame(minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityAddTraits(self.selected ? .isSelected : [])
    }
}
