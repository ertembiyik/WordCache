public import Foundation
import SQLiteData
public import WordModelKit

extension Vocabulary {
    /// Finishes even if the caller is cancelled: only a saved token can take a published link down.
    public func share(_ snapshot: PackSnapshot, using client: PackClient) async throws -> URL {
        try Task.checkCancellation()
        return try await Task { try await self.publish(snapshot, using: client) }.value
    }

    private func publish(_ snapshot: PackSnapshot, using client: PackClient) async throws -> URL {
        if let id = snapshot.pack.shareID {
            return try PackClient.url(id)
        }
        let receipt = try await client.upload(snapshot.document())
        do {
            try await self.database.write { db in
                guard var pack = try WordPack.find(snapshot.pack.id).fetchOne(db), pack.shareID == nil else {
                    throw WordPackDocument.Failure.changed
                }
                pack.shareID = receipt.id
                pack.deleteToken = receipt.deleteToken
                try WordPack.update(pack).execute(db)
            }
        } catch {
            try await client.delete(receipt.id, token: receipt.deleteToken)
            throw WordPackDocument.Failure.changed
        }
        return receipt.url
    }

    public func revoke(_ pack: WordPack, using client: PackClient) async throws {
        guard let id = pack.shareID, let token = pack.deleteToken else {
            throw WordPackDocument.Failure.invalid
        }
        try await client.delete(id, token: token)
        try await self.database.write { db in
            guard var current = try WordPack.find(pack.id).fetchOne(db), current.shareID == id else {
                return
            }
            current.shareID = nil
            current.deleteToken = nil
            try WordPack.update(current).execute(db)
        }
    }
}
