public import Foundation

extension Locale.Language {

    /// "English (United Kingdom)" for a regional variant, "English" otherwise, in the person's own language.
    public var fullDisplayName: String {
        Locale.current.localizedString(forIdentifier: self.minimalIdentifier) ?? self.minimalIdentifier
    }

    /// "English", in the person's own language.
    public var displayName: String {
        let code = self.languageCode?.identifier ?? self.minimalIdentifier
        return Locale.current.localizedString(forLanguageCode: code) ?? code
    }

    /// The flag of the language's region, or of the region it's most likely spoken in ("en" → 🇺🇸).
    public var flag: String {
        let region = self.region ?? Locale.Language(identifier: self.maximalIdentifier).region
        guard let code = region?.identifier, code.count == 2 else {
            return "🏳️"
        }

        let base: UInt32 = 0x1F1E6 - 65
        let scalars = code.uppercased().unicodeScalars.compactMap { Unicode.Scalar(base + $0.value) }
        return String(String.UnicodeScalarView(scalars))
    }

    /// "English 🇺🇸"
    public var titleWithFlag: String {
        "\(self.displayName) \(self.flag)"
    }

    /// The locale speech and text input use for this language.
    public var locale: Locale {
        Locale(identifier: self.maximalIdentifier)
    }

}
