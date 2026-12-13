import FactoryKit
import Foundation
import LearningKit
import Observation
import WordModelKit
import WordsKit

/// Where the app is: the tab, on a Mac also the sidebar's filter for the Words tab, and the sheet on top. Notification
/// taps, the Add Word shortcut and the Mac's menus steer it.
@MainActor
@Observable
final class AppNavigation {

    #if os(macOS)
    enum Tab: Hashable {
        case words
        case packs
        case learn
        case statistics
    }

    /// Optional only because a sidebar can have nothing selected; the window then shows every word.
    var wordsFilter: WordsFilter? = .all
    #else
    enum Tab: Hashable {
        case words
        case packs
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
    var packPath = [PackDestination]()
    var incoming: Incoming?
    var error: any Error?
    @ObservationIgnored private var opening: Task<Void, Never>?
    @ObservationIgnored @Injected(\Container.vocabulary) private var vocabulary
    @ObservationIgnored @Injected(\Container.packClient) private var client

    struct Incoming: Identifiable {
        let id = UUID()
        let document: WordPackDocument
        let shareID: String?
    }

    func openPack(_ id: UUID, study: Bool = false) {
        self.opening?.cancel()
        self.incoming = nil
        self.sheet = nil
        self.tab = .packs
        self.packPath = study ? [.pack(id), .study(id)] : [.pack(id)]
    }

    func open(_ url: URL) {
        guard let link = PackLink(url) else {
            return
        }
        self.opening?.cancel()
        self.sheet = nil
        self.incoming = nil
        self.opening = Task {
            do {
                let next: Incoming
                switch link {
                case .shared(let shareID):
                    if let pack = try await self.vocabulary.sharedPack(shareID) {
                        try Task.checkCancellation()
                        self.openPack(pack.id)
                        return
                    }
                    next = try await Incoming(document: self.client.fetch(shareID), shareID: shareID)

                case .file(let file):
                    next = try await Incoming(document: PackLink.read(file), shareID: nil)
                }
                try Task.checkCancellation()
                self.incoming = next
            } catch {
                if !Task.isCancelled {
                    self.error = error
                }
            }
        }
    }

    func openCapture(startsListening: Bool) {
        self.sheet = .capture(startsListening: startsListening)
    }

    func openLearn() {
        self.sheet = nil
        self.tab = .learn
    }

}
