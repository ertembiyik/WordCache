import FactoryKit
import Foundation
import LearningKit
import NavigatorUI
import Observation
import WordModelKit
import WordsKit

@MainActor
@Observable
final class AppNavigation: NavigationRouteHandling {

    #if os(macOS)
    enum Tab: Hashable {
        case words
        case packs
        case learn
        case statistics
    }

    var wordsFilter = WordsFilter.all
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
    // The Mac sidebar removes the stack when another tab is selected.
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

    func route(to route: PackRoute, with _: Navigator) {
        switch route {
        case .link(let link): self.open(link)
        case .show(let destination): self.show(destination)
        }
    }

    func show(_ destination: PackDestination) {
        self.cancelOpening()
        self.tab = .packs
        self.packPath = destination.path
    }

    private func cancelOpening() {
        self.opening?.cancel()
        self.opening = nil
        self.sheet = nil
        self.incoming = nil
        self.error = nil
    }

    private func open(_ link: PackLink) {
        self.cancelOpening()
        self.opening = Task {
            do {
                let next: Incoming
                switch link {
                case .shared(let shareID):
                    if let pack = try await self.vocabulary.sharedPack(shareID) {
                        try Task.checkCancellation()
                        self.show(.pack(pack.id))
                        return
                    }
                    try Task.checkCancellation()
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
        self.cancelOpening()
        self.sheet = .capture(startsListening: startsListening)
    }

    func openLearn() {
        self.cancelOpening()
        self.tab = .learn
    }

}
