import ComponentKit
import Foundation
import LearningKit
import SwiftUI
import WordModelKit

/// One shareable card. Each says one thing: some of the person's words under their count, or a streak.
struct StatsCard: Identifiable, Equatable {

    enum Look: Equatable {
        case indexCard
        case receipt
    }

    enum Content: Equatable {
        /// A count over the words it counts, newest first.
        case words(label: String, count: Int, words: [Word], look: Look)
        /// One big number over its name.
        case milestone(number: Int, label: String)
    }

    let id: String

    let language: Locale.Language

    /// "Last 7 days", "All Time"; nil when the number has no period, like a streak.
    let caption: String?

    let color: Color

    let content: Content

    let date: Date

}

extension StatsCard {

    /// A words card needs at least this many words to be worth posting.
    private static let wordFloor = 3

    /// The cards a period has earned, best first. Empty when there's nothing a person would want to show: a card
    /// never carries a zero.
    static func cards(for value: StatisticsRequest.Value,
                      language: Locale.Language,
                      range: String,
                      date: Date = Date()) -> [StatsCard] {
        var cards = [StatsCard]()
        let added = value.statistics.total(.added)
        let mastered = value.statistics.total(.mastered)

        func card(_ id: String, caption: String?, color: Color, _ content: Content) -> StatsCard {
            StatsCard(id: id, language: language, caption: caption, color: color, content: content, date: date)
        }

        // The words carry a card: the period's new ones, or with none of those the newest of all under the total.
        let newest: (caption: String, label: String, count: Int, words: [Word]) =
            value.newWords.count >= Self.wordFloor
                ? (range, StatsKitStrings.Statistics.Share.newWords, added, value.newWords)
                : (
                    StatsKitStrings.Statistics.AllTime.header,
                    StatsKitStrings.Statistics.AllTime.words,
                    value.wordCount,
                    value.recentWords,
                )
        if newest.words.count >= Self.wordFloor {
            for (id, look) in [("words.card", Look.indexCard), ("words.receipt", Look.receipt)] {
                cards.append(card(id, caption: newest.caption, color: Stage.new.color, .words(
                    label: newest.label,
                    count: newest.count,
                    words: newest.words,
                    look: look,
                )))
            }
        }
        if value.masteredWords.count >= Self.wordFloor {
            cards.append(card("mastered.card", caption: range, color: Stage.mastered.color, .words(
                label: StatsKitStrings.Statistics.Metric.mastered,
                count: mastered,
                words: value.masteredWords,
                look: .indexCard,
            )))
        }

        // The one number that explains itself without the words under it.
        if value.streak >= 5 {
            cards.append(card("streak", caption: nil, color: Stage.learning.color, .milestone(
                number: value.streak,
                label: StatsKitStrings.Statistics.Share.streak(value.streak),
            )))
        }
        return cards
    }

}
