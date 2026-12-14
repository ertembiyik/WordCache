#if !os(watchOS)
public import Foundation
import Translation

public enum OnDeviceTranslator {
    @concurrent
    public static func translate(_ text: String,
                                 from source: Locale.Language,
                                 to target: Locale.Language) async throws -> String {
        let session = TranslationSession(installedSource: source, target: target)
        return try await session.translate(text).targetText
    }
}
#endif
