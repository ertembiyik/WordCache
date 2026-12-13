import Foundation
import Translation

extension WordTools {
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
