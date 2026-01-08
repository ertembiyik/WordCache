import SwiftUI
import NavigatorUI

enum LearnScreenDestinations: NavigationDestination {

    case settings

    var body: some View {
        switch self {
        case .settings:
            SettingsScreenView()
        }
    }

    var method: NavigationMethod {
        switch self {
        case .settings:
                .sheet
        }
    }
}
