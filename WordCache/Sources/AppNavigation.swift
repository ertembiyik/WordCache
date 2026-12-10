import Observation
#if os(macOS)
import WordsKit
#endif

/// Where the app is: the tab (iPhone and iPad) or the sidebar's selection (Mac), and the sheet on top. Notification
/// taps, the Add Word shortcut and the Mac's menus steer it.
@MainActor
@Observable
final class AppNavigation {

    #if os(macOS)
    enum Section: Hashable {
        case words(WordsFilter)
        case learn
        case statistics
    }

    /// Optional only because a sidebar can have nothing selected; the window then shows every word.
    var section: Section? = .words(.all)
    #else
    enum Tab: Hashable {
        case words
        case learn
        case add
    }

    var tab = Tab.words
    #endif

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
        #if os(macOS)
        self.section = .learn
        #else
        self.tab = .learn
        #endif
    }

}
