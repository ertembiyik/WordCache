import WordModelKit

extension WordPack.Tint {
    var name: String {
        switch self {
        case .indigo: WordsKitStrings.Cover.indigo
        case .blue: WordsKitStrings.Cover.blue
        case .teal: WordsKitStrings.Cover.teal
        case .mint: WordsKitStrings.Cover.mint
        case .yellow: WordsKitStrings.Cover.yellow
        case .orange: WordsKitStrings.Cover.orange
        case .pink: WordsKitStrings.Cover.pink
        case .purple: WordsKitStrings.Cover.purple
        case .rgb: WordsKitStrings.Cover.custom
        }
    }
}
