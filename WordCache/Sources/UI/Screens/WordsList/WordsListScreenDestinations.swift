import SwiftUI
import NavigatorUI

enum WordsListScreenDestinations: NavigationDestination {

    case settings
    case archive(selectedLanguage: Locale.Language)

    var body: some View {
        switch self {
        case .settings:
            SettingsScreenView()
        case .archive(let selectedLanguage):
            ArchivedWordsScreenView(selectedLanguage: selectedLanguage)
        }
    }

    var method: NavigationMethod {
        switch self {
        case .settings:
                .sheet
        case .archive:
                .push
        }
    }
}
