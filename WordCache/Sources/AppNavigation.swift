import Observation
#if os(macOS)
import WordsKit
#endif

/// Where the app is: the tab, on a Mac also the sidebar's filter for the Words tab, and the sheet on top. Notification
/// taps, the Add Word shortcut and the Mac's menus steer it.
@MainActor
@Observable
final class AppNavigation {

    #if os(macOS)
    enum Tab: Hashable {
        case words
        case learn
        case statistics
    }

    /// Optional only because a sidebar can have nothing selected; the window then shows every word.
    var wordsFilter: WordsFilter? = .all
    #else
    enum Tab: Hashable {
        case words
        case learn
        case add
    }
    #endif

    var tab = Tab.words

    enum Sheet: Identifiable, Hashable {
        case capture(startsListening: Bool)
        #if os(iOS)
        case settings
        #endif

        var id: Self {
            self
        }
    }

    var sheet: Sheet?

    func openCapture(startsListening: Bool) {
        self.sheet = .capture(startsListening: startsListening)
    }

    func openLearn() {
        self.sheet = nil
        self.tab = .learn
    }

}
