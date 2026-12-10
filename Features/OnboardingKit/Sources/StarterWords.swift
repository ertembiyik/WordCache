import Foundation

/// A first word to pick, so nobody has to think of one.
struct StarterWord: Identifiable, Hashable {

    let term: String

    let translation: String

    var id: String {
        self.term
    }

}

enum StarterWords {

    /// The same six words in each language Apple's translation offers, keyed by language code; Chinese in
    /// traditional characters is "zh-Hant".
    private static let words: [String: [String]] = [
        "ar": ["فراشة", "شروق الشمس", "همسة", "منارة", "دافئ", "رحلة"],
        "da": ["sommerfugl", "solopgang", "hvisken", "fyrtårn", "hyggelig", "rejse"],
        "de": ["Schmetterling", "Sonnenaufgang", "Flüstern", "Leuchtturm", "gemütlich", "Reise"],
        "en": ["butterfly", "sunrise", "whisper", "lighthouse", "cozy", "journey"],
        "es": ["mariposa", "amanecer", "susurro", "faro", "acogedor", "viaje"],
        "fi": ["perhonen", "auringonnousu", "kuiskaus", "majakka", "kodikas", "matka"],
        "fr": ["papillon", "lever du soleil", "murmure", "phare", "douillet", "voyage"],
        "he": ["פרפר", "זריחה", "לחישה", "מגדלור", "נעים", "מסע"],
        "hi": ["तितली", "सूर्योदय", "फुसफुसाहट", "प्रकाशस्तंभ", "आरामदायक", "यात्रा"],
        "id": ["kupu-kupu", "matahari terbit", "bisikan", "mercusuar", "nyaman", "perjalanan"],
        "it": ["farfalla", "alba", "sussurro", "faro", "accogliente", "viaggio"],
        "ja": ["蝶", "日の出", "ささやき", "灯台", "居心地のいい", "旅"],
        "ko": ["나비", "일출", "속삭임", "등대", "아늑한", "여행"],
        "ms": ["rama-rama", "matahari terbit", "bisikan", "rumah api", "selesa", "perjalanan"],
        "nb": ["sommerfugl", "soloppgang", "hvisking", "fyrtårn", "koselig", "reise"],
        "nl": ["vlinder", "zonsopgang", "gefluister", "vuurtoren", "gezellig", "reis"],
        "pl": ["motyl", "wschód słońca", "szept", "latarnia morska", "przytulny", "podróż"],
        "pt": ["borboleta", "nascer do sol", "sussurro", "farol", "aconchegante", "viagem"],
        "ru": ["бабочка", "рассвет", "шёпот", "маяк", "уютный", "путешествие"],
        "sv": ["fjäril", "soluppgång", "viskning", "fyr", "mysig", "resa"],
        "th": ["ผีเสื้อ", "พระอาทิตย์ขึ้น", "เสียงกระซิบ", "ประภาคาร", "อบอุ่น", "การเดินทาง"],
        "tr": ["kelebek", "gün doğumu", "fısıltı", "deniz feneri", "rahat", "yolculuk"],
        "uk": ["метелик", "світанок", "шепіт", "маяк", "затишний", "подорож"],
        "vi": ["con bướm", "bình minh", "lời thì thầm", "ngọn hải đăng", "ấm cúng", "hành trình"],
        "zh": ["蝴蝶", "日出", "低语", "灯塔", "舒适", "旅程"],
        "zh-Hant": ["蝴蝶", "日出", "低語", "燈塔", "舒適", "旅程"],
    ]

    /// Words of the learned language with their translations; empty when either language isn't covered.
    static func words(learned: Locale.Language, translation: Locale.Language) -> [StarterWord] {
        guard let learnedKey = self.key(for: learned),
              let translationKey = self.key(for: translation),
              learnedKey != translationKey,
              let terms = self.words[learnedKey],
              let translations = self.words[translationKey] else {
            return []
        }

        return zip(terms, translations).map { StarterWord(term: $0, translation: $1) }
    }

    private static func key(for language: Locale.Language) -> String? {
        guard let code = language.languageCode?.identifier else {
            return nil
        }

        let script = Locale.Language(identifier: language.maximalIdentifier).script?.identifier
        return code == "zh" && script == "Hant" ? "zh-Hant" : code
    }

}
