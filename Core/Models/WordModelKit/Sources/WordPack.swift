public import Foundation
public import SQLiteData

@Table("packs")
public struct WordPack: Identifiable, Hashable, Sendable {
    public enum Tint: RawRepresentable, Hashable, QueryBindable, Codable, Sendable {
        case indigo
        case blue
        case teal
        case mint
        case yellow
        case orange
        case pink
        case purple
        case rgb(UInt8, UInt8, UInt8)

        public static let presets: [Self] = [.indigo, .blue, .teal, .mint, .yellow, .orange, .pink, .purple]

        public var rawValue: String {
            switch self {
            case .indigo: "indigo"
            case .blue: "blue"
            case .teal: "teal"
            case .mint: "mint"
            case .yellow: "yellow"
            case .orange: "orange"
            case .pink: "pink"
            case .purple: "purple"
            case .rgb(let red, let green, let blue): String(format: "#%02X%02X%02X", red, green, blue)
            }
        }

        public init?(rawValue: String) {
            if let preset = Self.presets.first(where: { $0.rawValue == rawValue }) {
                self = preset
                return
            }
            guard rawValue.wholeMatch(of: /#[0-9a-fA-F]{6}/) != nil,
                  let value = UInt32(rawValue.dropFirst(), radix: 16) else {
                return nil
            }
            self = .rgb(UInt8(value >> 16), UInt8((value >> 8) & 255), UInt8(value & 255))
        }

        public init(from decoder: any Decoder) throws {
            guard let tint = try Self(rawValue: decoder.singleValueContainer().decode(String.self)) else {
                throw WordPackDocument.Failure.invalid
            }
            self = tint
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(self.rawValue)
        }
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

    /// The author as typed in a form: a field left blank means the pack has none.
    public static func author(typed text: String) -> String? {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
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

extension WordPack {
    public static func theme(starterKey: String?, title: String) -> (Tint, Icon) {
        let theme: (Tint, Icon)
        switch starterKey {
        case "everyday": theme = (.yellow, .sun)
        case "food": theme = (.orange, .food)
        case "travel": theme = (.blue, .airplane)
        case "home": theme = (.mint, .house)
        case "work": theme = (.purple, .work)
        case "feelings": theme = (.pink, .heart)
        case "plans": theme = (.teal, .coffee)
        case "reactions": theme = (.indigo, .chat)
        case "nuance": theme = (.orange, .leaf)
        case "idioms": theme = (.purple, .bolt)
        case "cafe": theme = (.orange, .coffee)
        case "concert": theme = (.indigo, .music)
        case "lost": theme = (.blue, .globe)
        case "friends": theme = (.pink, .chat)
        case "cooking": theme = (.mint, .food)
        case "film": theme = (.purple, .star)
        case "messages": theme = (.teal, .bolt)
        case "market": theme = (.orange, .house)
        case "outdoors": theme = (.mint, .leaf)
        case "stories": theme = (.blue, .book)
        case "boundaries": theme = (.indigo, .chat)
        case "pitch": theme = (.purple, .work)
        case "support": theme = (.pink, .heart)
        case "humor": theme = (.yellow, .sun)
        case "secondhand": theme = (.teal, .stack)
        default:
            let palette: [Tint] = [.indigo, .teal, .blue, .orange, .purple, .pink]
            theme = (palette[title.utf8.reduce(0) { $0 + Int($1) } % palette.count], .stack)
        }
        return theme
    }
}
