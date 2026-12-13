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

    /// Pale in light appearance, deep in dark, so the label colour reads on both (at least 9:1).
    func fill(for scheme: ColorScheme) -> Color {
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

}
