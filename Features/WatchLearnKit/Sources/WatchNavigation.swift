public import Observation

/// Shared navigation state for the Watch app so complication taps and forwarded reminders jump straight to Learn.
@MainActor
@Observable
public final class WatchNavigation {

    public enum Tab: Hashable {
        case statistics
        case game
        case words
    }

    public var tab = Tab.statistics

    public init() { }

    public func openLearn() {
        self.tab = .game
    }

}
