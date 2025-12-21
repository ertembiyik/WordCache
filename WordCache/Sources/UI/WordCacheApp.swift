import SwiftUI
import NavigatorUI
import SQLiteData
import FactoryKit

@main
struct WordCacheApp: App {

    private let navigator: Navigator = {
        let configuration: NavigationConfiguration = .init(
            verbosity: .info
        )

        return Navigator(configuration: configuration)
    }()

    init() {
        do {
            try prepareDependencies {
                $0.defaultDatabase = try WordCacheDatabase.create()
            }
        } catch {
            fatalError("Failed to prepare SQLiteData dependencies: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            WordsListScreenView()
                .navigationRoot(self.navigator)
        }
        .windowResizability(.contentMinSize)
    }

}
