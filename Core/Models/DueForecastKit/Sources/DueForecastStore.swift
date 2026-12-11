public import Foundation

/// Where the app that owns the database leaves the forecast for its widget: a file in the app group both belong to.
public struct DueForecastStore: Sendable {

    public enum Failure: Error {
        /// The bundle names no app group, or isn't signed into it.
        case noAppGroup
    }

    /// The Info.plist key under which the app and its widget extension name their shared app group.
    public static let appGroupInfoKey = "AppGroupIdentifier"

    private let appGroup: String?

    public init(bundle: Bundle = .main) {
        self.appGroup = bundle.object(forInfoDictionaryKey: Self.appGroupInfoKey) as? String
    }

    public func save(_ forecast: DueForecast) throws {
        try JSONEncoder().encode(forecast).write(to: self.fileURL(), options: .atomic)
    }

    /// `nil` until the app has saved a forecast.
    public func load() throws -> DueForecast? {
        let url = try self.fileURL()
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }

        return try JSONDecoder().decode(DueForecast.self, from: Data(contentsOf: url))
    }

    private func fileURL() throws -> URL {
        guard let appGroup = self.appGroup,
              !appGroup.isEmpty,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) else {
            throw Failure.noAppGroup
        }

        return container.appendingPathComponent("DueForecast.json")
    }

}
