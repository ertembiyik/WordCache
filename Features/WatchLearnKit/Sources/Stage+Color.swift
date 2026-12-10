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

}
