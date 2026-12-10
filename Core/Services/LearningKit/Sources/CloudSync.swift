import SQLiteData
import WordModelKit

/// Turns syncing with the person's private iCloud on and off, and remembers the choice for the next launch.
public struct CloudSync: Sendable {

    private let engine: SyncEngine?

    private let vocabulary: Vocabulary

    init(engine: SyncEngine?, vocabulary: Vocabulary) {
        self.engine = engine
        self.vocabulary = vocabulary
    }

    /// False in a build without the iCloud entitlement (a contributor's own signing).
    public var isAvailable: Bool {
        self.engine != nil
    }

    /// Turning it back on uploads what changed here meanwhile and downloads what changed elsewhere.
    public func setEnabled(_ isEnabled: Bool) async throws {
        try self.vocabulary.updateSettings { $0.iCloudSyncEnabled = isEnabled }
        guard isEnabled else {
            self.engine?.stop()
            return
        }

        do {
            try await self.engine?.start()
        } catch {
            try self.vocabulary.updateSettings { $0.iCloudSyncEnabled = false }
            throw error
        }
    }

}
