import Observation

/// Where the app is: the tab and the sheet on top. Notification taps and the Add Word shortcut steer it.
@MainActor
@Observable
final class AppNavigation {

    enum Tab: Hashable {
        case words
        case learn
        case add
    }

    enum Sheet: Identifiable, Hashable {
        case capture(startsListening: Bool)
        case settings
        case statistics

        var id: Self {
            self
        }
    }

    var tab = Tab.words

    var sheet: Sheet?

    func openCapture(startsListening: Bool) {
        self.sheet = .capture(startsListening: startsListening)
    }

    func openLearn() {
        self.sheet = nil
        self.tab = .learn
    }

}
