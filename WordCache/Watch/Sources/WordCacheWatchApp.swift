import SQLiteData
import SwiftUI
import WatchLearnKit
import WordModelKit

/// The Apple Watch app: its own database, synced with the person's other devices through their private iCloud.
@main
struct WordCacheWatchApp: App {

    init() {
        prepareDependencies {
            // swiftlint:disable:next force_try
            try! $0.bootstrapDatabase()
        }
        #if DEBUG
        Task {
            await SampleWords.seedIfRequested()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            WatchLearnView()
        }
    }

}
