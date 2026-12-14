public import Foundation
public import LearningKit
public import NavigatorUI

nonisolated public enum PackDestination: Hashable, Sendable {
    case pack(UUID)
    case study(UUID)

    public var path: [Self] {
        switch self {
        case .pack: [self]
        case .study(let id): [.pack(id), self]
        }
    }
}

nonisolated public enum PackRoute: NavigationRoutes, Sendable {
    case link(PackLink)
    case show(PackDestination)
}

public struct PackURLHandler: NavigationURLHandler {
    public init() { }

    public func handles(_ url: URL, with navigator: Navigator) -> Bool {
        guard let link = PackLink(url) else {
            return false
        }
        navigator.route(PackRoute.link(link))
        return true
    }
}
