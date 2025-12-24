import SwiftUI
import NavigatorUI

enum WordsListScreenViewDestinations: NavigationDestination {

    case new(source: Locale.Language, target: Locale.Language, supportedLanguages: [Locale.Language])

    var body: some View {
        switch self {
        case .new(let source, let target, let supportedLanguages):
            NewWordScreenView(sourceLanguage: source, targetLanguage: target, supportedLanguages: supportedLanguages)
        }
    }

    var method: NavigationMethod {
        switch self {
        case .new:
                .sheet
        }
    }
}
