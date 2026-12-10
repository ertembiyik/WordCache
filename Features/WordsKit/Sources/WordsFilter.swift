import ComponentKit
public import WordModelKit

/// Which words the Mac window lists: the sidebar's rows.
public enum WordsFilter: Hashable, Sendable {
    case all
    case stage(Stage)
    case archived

    var stage: Stage? {
        guard case .stage(let stage) = self else {
            return nil
        }

        return stage
    }

    var title: String {
        switch self {
        case .all:
            WordsKitStrings.Words.title
        case .stage(let stage):
            stage.title
        case .archived:
            WordsKitStrings.Words.archived
        }
    }
}
