public import SwiftUI

/// A flashcard's soft colour. A word keeps its colour: the tint comes from the word's id, not from where it sits in a
/// stack.
public enum CardTint: CaseIterable, Sendable {

    case butter

    case peach

    case rose

    case lilac

    case sky

    case mint

    public init(id: UUID) {
        let bytes = withUnsafeBytes(of: id.uuid) { Array($0) }
        let sum = bytes.reduce(0) { $0 + Int($1) }
        self = Self.allCases[sum % Self.allCases.count]
    }

    /// A tint for each card of a stack, in the stack's order: a card takes its own tint unless one of the two cards
    /// before it has it, and then the next free one, so no colour comes twice within three cards in a row.
    public static func spread(over ids: [UUID]) -> [UUID: CardTint] {
        var tints = [UUID: CardTint]()
        var recent = [CardTint]()
        for id in ids {
            let own = CardTint(id: id)
            let start = Self.allCases.firstIndex(of: own) ?? 0
            let tint = (0..<Self.allCases.count)
                .map { Self.allCases[(start + $0) % Self.allCases.count] }
                .first { !recent.contains($0) } ?? own
            tints[id] = tint
            recent = Array((recent + [tint]).suffix(2))
        }
        return tints
    }

    /// Pale in light appearance, deep in dark, so the label colour reads on both (at least 9:1).
    public func fill(for scheme: ColorScheme) -> Color {
        let hex: UInt32 =
            switch (self, scheme) {
            case (.butter, .dark): 0x4A3D12
            case (.butter, _): 0xFBEBB0
            case (.peach, .dark): 0x55301B
            case (.peach, _): 0xFCD9C2
            case (.rose, .dark): 0x55222F
            case (.rose, _): 0xF9D0DA
            case (.lilac, .dark): 0x352C5E
            case (.lilac, _): 0xE1D9FA
            case (.sky, .dark): 0x1B3B59
            case (.sky, _): 0xCDE5FB
            case (.mint, .dark): 0x1C4530
            case (.mint, _): 0xCFEDD8
            }
        return Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
        )
    }

    /// The card's rim: a translucent white that lifts the edge off the fill without drawing a line.
    func bezel(for scheme: ColorScheme) -> Color {
        .white.opacity(scheme == .dark ? 0.12 : 0.5)
    }

}
