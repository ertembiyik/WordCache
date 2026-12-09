public import SwiftUI
public import WordModelKit

/// A word's stage as one small glyph: a dashed circle while new, half filled while learning, a tick once mastered.
public struct StageIcon: View {

    private let stage: Stage

    public init(stage: Stage) {
        self.stage = stage
    }

    public var body: some View {
        Image(systemName: self.systemName)
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(self.stage.color)
            .contentTransition(.symbolEffect(.replace))
            .accessibilityLabel(self.stage.title)
    }

    private var systemName: String {
        switch self.stage {
        case .new:
            "circle.dashed"
        case .learning:
            "circle.bottomhalf.filled"
        case .mastered:
            "checkmark.circle.fill"
        }
    }

}

extension Stage {

    public var title: String {
        switch self {
        case .new:
            ComponentKitStrings.Stage.new
        case .learning:
            ComponentKitStrings.Stage.learning
        case .mastered:
            ComponentKitStrings.Stage.mastered
        }
    }

    public var color: Color {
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
