public import Foundation
public import SQLiteData

@Table("packs")
public struct WordPack: Identifiable, Hashable, Sendable {
    public enum Origin: String, QueryBindable, Sendable {
        case own
        case shared
        case starter
    }

    public let id: UUID
    public var title: String
    public var author: String?
    public let learn: String
    public let speak: String
    public var firstTime: String?
    public var secondTime: String?
    public var remindersEnabled: Bool
    public let origin: Origin
    public let starterKey: String?
    public var shareID: String?
    public var deleteToken: String?
    @Column(as: Date.SecondsRepresentation.self) public let createdAt: Date

    public var times: [String] {
        [self.firstTime, self.secondTime].compactMap(\.self)
    }

    public var minutes: [Int] {
        Self.minutes(for: self.times)
    }

    public static func minutes(for times: [String]) -> [Int] {
        times.compactMap { time in
            guard let hour = Int(time.prefix(2)), let minute = Int(time.suffix(2)) else {
                return nil
            }
            return hour * 60 + minute
        }
    }

    public init(document: WordPackDocument,
                origin: Origin,
                starterKey: String? = nil,
                shareID: String? = nil,
                remindersEnabled: Bool = false) {
        self.id = UUID()
        self.title = document.title
        self.author = document.author
        self.learn = document.learn
        self.speak = document.speak
        self.firstTime = document.reminders?.first
        self.secondTime = document.reminders?.dropFirst().first
        self.remindersEnabled = remindersEnabled && self.firstTime != nil
        self.origin = origin
        self.starterKey = starterKey
        self.shareID = shareID
        self.createdAt = Date()
    }
}
