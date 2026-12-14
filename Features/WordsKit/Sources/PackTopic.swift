import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

typealias PackTopic = StarterPack.Topic

extension StarterPack {
    var cover: PackCover {
        PackCover(starterKey: self.id, title: self.document.title, icon: self.document.icon)
    }
}

extension PackTopic {
    var title: String {
        switch self {
        case .chat: WordsKitStrings.Topic.chat
        case .entertainment: WordsKitStrings.Topic.entertainment
        case .travel: WordsKitStrings.Topic.travel
        case .food: WordsKitStrings.Topic.food
        case .work: WordsKitStrings.Topic.work
        case .relationships: WordsKitStrings.Topic.relationships
        case .shopping: WordsKitStrings.Topic.shopping
        }
    }

    var heading: String {
        switch self {
        case .chat: WordsKitStrings.Collection.chat
        case .entertainment: WordsKitStrings.Collection.entertainment
        case .travel: WordsKitStrings.Collection.travel
        case .food: WordsKitStrings.Collection.food
        case .work: WordsKitStrings.Collection.work
        case .relationships: WordsKitStrings.Collection.relationships
        case .shopping: WordsKitStrings.Collection.shopping
        }
    }

    var symbol: String {
        switch self {
        case .chat: "bubble.left.and.bubble.right.fill"
        case .entertainment: "popcorn.fill"
        case .travel: "airplane"
        case .food: "fork.knife"
        case .work: "briefcase.fill"
        case .relationships: "heart.fill"
        case .shopping: "bag.fill"
        }
    }

    var tint: Color {
        switch self {
        case .chat: .green
        case .entertainment: .purple
        case .travel: .blue
        case .food: .orange
        case .work: .indigo
        case .relationships: .pink
        case .shopping: .teal
        }
    }

    func packs(in catalog: [StarterPack]) -> [StarterPack] {
        catalog.filter { $0.topic == self }
    }
}
