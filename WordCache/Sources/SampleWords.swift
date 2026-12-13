#if DEBUG
import FactoryKit
import Foundation
import LearningKit
import OSLog
import WordModelKit

enum SampleWords {

    private static let samples = [
        "en": ["dog", "cat", "window", "bridge", "forget", "warm", "journey", "umbrella"],
        "es": ["perro", "gato", "ventana", "puente", "olvidar", "cálido", "viaje", "paraguas"],
        "ar": ["كلب", "قطة", "نافذة", "جسر", "ينسى", "دافئ", "رحلة", "مظلة"],
        "zh-Hans": ["狗", "猫", "窗户", "桥", "忘记", "温暖", "旅程", "雨伞"],
        "zh-Hant": ["狗", "貓", "窗戶", "橋", "忘記", "溫暖", "旅程", "雨傘"],
        "fr": ["chien", "chat", "fenêtre", "pont", "oublier", "chaud", "voyage", "parapluie"],
        "de": ["Hund", "Katze", "Fenster", "Brücke", "vergessen", "warm", "Reise", "Regenschirm"],
        "hi": ["कुत्ता", "बिल्ली", "खिड़की", "पुल", "भूलना", "गर्म", "यात्रा", "छाता"],
        "it": ["cane", "gatto", "finestra", "ponte", "dimenticare", "caldo", "viaggio", "ombrello"],
        "ja": ["犬", "猫", "窓", "橋", "忘れる", "暖かい", "旅", "傘"],
        "pl": ["pies", "kot", "okno", "most", "zapomnieć", "ciepły", "podróż", "parasol"],
        "pt": ["cachorro", "gato", "janela", "ponte", "esquecer", "quente", "viagem", "guarda-chuva"],
        "ru": ["собака", "кошка", "окно", "мост", "забывать", "тёплый", "путешествие", "зонт"],
        "tr": ["köpek", "kedi", "pencere", "köprü", "unutmak", "sıcak", "yolculuk", "şemsiye"],
        "uk": ["собака", "кіт", "вікно", "міст", "забувати", "теплий", "подорож", "парасолька"],
    ]

    static func seedIfRequested() async {
        guard ProcessInfo.processInfo.arguments.contains("-seedSampleWords") else {
            return
        }

        let vocabulary = Container.shared.vocabulary()
        do {
            guard try await vocabulary.stats().wordCount == 0 else {
                return
            }

            let listing = UserDefaults.standard.string(forKey: "sampleListing").flatMap { self.samples[$0] == nil ? nil : $0 }
            let source = listing == nil ? "de" : (listing == "en" ? "es" : "en")
            let target = listing ?? "en"
            let learned = Locale.Language(identifier: source)
            let spoken = Locale.Language(identifier: target)
            try vocabulary.updateSettings {
                $0.selectedLanguage = learned
                $0.translationLanguage = spoken
                $0.hasSeenOnboarding = true
            }
            let now = Date()
            var pairs = [
                ("der Hund", "the dog", 6),
                ("die Katze", "the cat", 5),
                ("das Fenster", "the window", 2),
                ("die Brücke", "the bridge", 1),
                ("vergessen", "to forget", 0),
                ("gemütlich", "cosy", 0),
                ("die Sehnsucht", "longing", 0),
                ("der Regenschirm", "the umbrella", 0),
            ]
            if listing != nil, let terms = self.samples[source], let translations = self.samples[target] {
                pairs = pairs.enumerated().map { index, pair in (terms[index], translations[index], pair.2) }
            }
            for (index, (term, translation, reviews)) in pairs.enumerated() {
                let created = now.addingTimeInterval(-Double(pairs.count - index) * 86_400 * 7)
                var word = try vocabulary.add(
                    term: term,
                    translation: translation,
                    sourceLanguage: learned,
                    targetLanguage: spoken,
                    at: created,
                )
                var reviewedAt = created
                for _ in 0..<reviews {
                    word = try await vocabulary.grade(word, .remembered, at: reviewedAt)
                    reviewedAt = min(word.memory.dueAt, now)
                }
            }
        } catch {
            Logger(subsystem: "com.ertembiyik.WordCache", category: "app")
                .error("Couldn't seed sample words: \(error, privacy: .public)")
        }
    }

}
#endif
