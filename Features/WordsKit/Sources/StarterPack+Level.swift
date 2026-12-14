import ComponentKit
import LearningKit

extension StarterPack.Level {
    var title: String {
        switch self {
        case .starter: WordsKitStrings.Packs.beginner
        case .intermediate: WordsKitStrings.Packs.intermediate
        case .advanced: WordsKitStrings.Packs.advanced
        }
    }

    static func description(key: String?, count: Int) -> String {
        let words = ComponentKitStrings.Pack.words(count)
        guard let key, let level = StarterPack.metadata(for: key)?.level else {
            return words
        }
        return "\(level.title) · \(words)"
    }
}
