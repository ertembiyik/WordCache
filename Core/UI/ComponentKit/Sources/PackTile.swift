public import SwiftUI

public struct PackTile: View {
    @Environment(\.colorScheme) private var scheme
    private let key: String
    private let title: String
    private let count: Int?
    private let selected: Bool

    public init(key: String, title: String, count: Int? = nil, selected: Bool = false) {
        self.key = key
        self.title = title
        self.count = count
        self.selected = selected
    }

    public static func tint(for key: String) -> CardTint {
        switch key {
        case "food": .peach
        case "travel": .sky
        case "home": .mint
        case "work": .lilac
        case "feelings": .rose
        default: .butter
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(self.title).font(.system(.headline, design: .rounded))
            if let count = self.count {
                Spacer(minLength: 16)
                Text(ComponentKitStrings.Pack.words(count)).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: self.count == nil ? 80 : 116, alignment: .topLeading)
        .background(Self.tint(for: self.key).fill(for: self.scheme), in: .rect(cornerRadius: 22))
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.35), lineWidth: 3) }
        .overlay {
            if self.selected {
                RoundedRectangle(cornerRadius: 25).inset(by: -3).stroke(.primary, lineWidth: 2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(self.selected ? .isSelected : [])
    }
}
