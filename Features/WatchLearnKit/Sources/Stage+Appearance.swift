import SwiftUI
import WordModelKit

extension Stage {

    /// The stage colours of the iPhone app: blue while new, orange while learning, green once mastered.
    var color: Color {
        switch self {
        case .new:
            .blue
        case .learning:
            .orange
        case .mastered:
            .green
        }
    }

    /// The stage glyphs of the iPhone app, as system symbols: a dotted ring, a half-filled one, a tick.
    var symbolName: String {
        switch self {
        case .new:
            "circle.dotted"
        case .learning:
            "circle.lefthalf.filled"
        case .mastered:
            "checkmark.circle.fill"
        }
    }

    var title: String {
        switch self {
        case .new:
            WatchLearnKitStrings.Stage.new
        case .learning:
            WatchLearnKitStrings.Stage.learning
        case .mastered:
            WatchLearnKitStrings.Stage.mastered
        }
    }

}
