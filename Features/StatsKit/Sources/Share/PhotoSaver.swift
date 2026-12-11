#if os(iOS)
import Foundation
import Photos

/// Adds a card to the photo library, with permission to add only.
enum PhotoSaver {

    struct Denied: LocalizedError {

        var errorDescription: String? {
            StatsKitStrings.Statistics.Share.saveDenied
        }

    }

    nonisolated static func save(_ png: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw Denied()
        }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
        }
    }

}
#endif
