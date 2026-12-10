import AppIntents

/// "Add a word in WordCache": opens the app listening, for Siri, Spotlight and the Action Button.
struct AddWordIntent: AppIntent {

    /// App Intents reads its text by key from the app's Localizable table, not through the generated accessors.
    static let title: LocalizedStringResource = "intent.addWord.title"

    static let description = IntentDescription("intent.addWord.description")

    static let supportedModes = IntentModes.foreground(.immediate)

    @AppDependency private var navigation: AppNavigation

    @MainActor
    func perform() async throws -> some IntentResult {
        self.navigation.openCapture(startsListening: true)
        return .result()
    }

}

struct WordCacheShortcuts: AppShortcutsProvider {

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddWordIntent(),
            // Translated in each language's AppShortcuts.strings, keyed by these English phrases.
            phrases: [
                "Add a word in \(.applicationName)",
                "Save a word to \(.applicationName)",
            ],
            shortTitle: "intent.addWord.title",
            systemImageName: "plus.bubble",
        )
    }

}
