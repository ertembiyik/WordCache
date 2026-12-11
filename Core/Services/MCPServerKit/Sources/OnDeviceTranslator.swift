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

    /// Every language this Mac can translate into `target` on device, and whether that pair is already downloaded.
    @concurrent
    static func languages(translatingTo target: Locale.Language) async -> [WordTools.OnDeviceLanguage] {
        let availability = LanguageAvailability()
        var languages = [WordTools.OnDeviceLanguage]()
        for language in await availability.supportedLanguages where language.minimalIdentifier != target.minimalIdentifier {
            switch await availability.status(from: language, to: target) {
            case .installed:
                languages.append(WordTools.OnDeviceLanguage(language: language, isInstalled: true))
            case .supported:
                languages.append(WordTools.OnDeviceLanguage(language: language, isInstalled: false))
            case .unsupported:
                continue
            @unknown default:
                continue
            }
        }
        return languages
    }

}
