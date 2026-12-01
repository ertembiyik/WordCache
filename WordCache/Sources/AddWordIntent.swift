import AppIntents

/// "Add a word in WordCache": opens the app listening, for Siri, Spotlight and the Action Button.
struct AddWordIntent: AppIntent {

    static let title: LocalizedStringResource = "Add a Word"

    static let description = IntentDescription("Opens WordCache listening, so you can say the word you want to remember.")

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
            phrases: [
                "Add a word in \(.applicationName)",
                "Save a word to \(.applicationName)",
            ],
            shortTitle: "Add a Word",
            systemImageName: "plus.bubble",
        )
    }

}
