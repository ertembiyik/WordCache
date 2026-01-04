import Foundation

enum RootTabItem: Int, Identifiable {
    case words
    case learn
    case new

    var id: String {
        "\(self)"
    }

    var title: String {
        switch self {
        case .words:
            return "Words"
        case .learn:
            return "Learn"
        case .new:
            return "New"
        }
    }

    var iconSystemName: String {
        switch self {
        case .words:
            return "list.clipboard"
        case .learn:
            return "globe.desk"
        case .new:
            return "plus"
        }
    }
}
