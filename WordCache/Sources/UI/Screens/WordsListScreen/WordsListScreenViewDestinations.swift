import SwiftUI
import NavigatorUI

enum WordsListScreenViewDestinations: NavigationDestination {

    case new(source: WordLanguage, target: WordLanguage)

    var body: some View {
        switch self {
        case .new(let source, let target):
            NewWordScreenView(sourceLanguage: source, targetLanguage: target)
        }
    }

    var method: NavigationMethod {
        switch self {
        case .new:
                .sheet
        }
    }
}
