#if os(macOS)
public import SwiftUI

/// The Mac's Help menu: where the project lives and what it does with the person's words, in place of a help book
/// the app doesn't have.
public struct HelpCommands: Commands {

    public init() { }

    public var body: some Commands {
        CommandGroup(replacing: .help) {
            Link(SettingsKitStrings.Settings.github, destination: AppLinks.repository)
            Link(SettingsKitStrings.Settings.privacyPolicy, destination: AppLinks.privacyPolicy)
        }
    }

}
#endif
