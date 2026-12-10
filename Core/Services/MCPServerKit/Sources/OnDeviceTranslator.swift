import Foundation
import Translation

/// Apple's on-device translation without any interface: it works for language pairs the person has already
/// downloaded, and throws for the rest, since only the system's own sheet may ask to download one.
enum OnDeviceTranslator {

    @concurrent
    static func translate(_ text: String, from source: Locale.Language, to target: Locale.Language) async throws -> String {
        let session = TranslationSession(installedSource: source, target: target)
        return try await session.translate(text).targetText
    }

}
