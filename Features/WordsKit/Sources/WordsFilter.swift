import ComponentKit
public import WordModelKit

/// Which words the Mac window lists.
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

}
