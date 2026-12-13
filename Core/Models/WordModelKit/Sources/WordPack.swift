public import Foundation
public import SQLiteData

@Table("packs")
public struct WordPack: Identifiable, Hashable, Sendable {
    public enum Tint: String, CaseIterable, QueryBindable, Codable, Sendable {
        case indigo
        case blue
        case teal
        case mint
        case yellow
        case orange
        case pink
        case purple
    }

    public enum Icon: String, CaseIterable, QueryBindable, Codable, Sendable {
        case stack = "rectangle.stack.fill"
        case sun = "sun.max.fill"
        case food = "fork.knife"
        case airplane
        case house = "house.fill"
        case work = "briefcase.fill"
        case heart = "heart.fill"
        case chat = "bubble.left.and.bubble.right.fill"
        case bolt = "bolt.fill"
        case book = "book.fill"
        case star = "star.fill"
        case music = "music.note"
        case globe = "globe.americas.fill"
        case study = "graduationcap.fill"
        case leaf = "leaf.fill"
        case coffee = "cup.and.saucer.fill"
    }

    public enum Origin: String, QueryBindable, Sendable {
        case own
        case shared
        case starter
    }

    public let id: UUID
    public var title: String
    public var color: Tint?
    public var icon: Icon?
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
        self.color = document.color
        self.icon = document.icon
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
