import ComponentKit
import Foundation
import LearningKit
import SwiftUI
import WordModelKit

/// One shareable card. Each says one thing: the words of a period, or a single number worth showing.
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
        let reviewed = value.statistics.total(.reviewed)

        func card(_ id: String, caption: String?, color: Color, _ content: Content) -> StatsCard {
            StatsCard(id: id, language: language, caption: caption, color: color, content: content, date: date)
        }

        if value.newWords.count >= Self.wordFloor {
            for (id, look) in [("new.card", Look.indexCard), ("new.receipt", Look.receipt)] {
                cards.append(card(id, caption: range, color: Stage.new.color, .words(
                    label: StatsKitStrings.Statistics.Share.newWords,
                    count: added,
                    words: value.newWords,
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

        // One milestone: the first that clears its floor.
        if value.streak >= 5 {
            cards.append(card("streak", caption: nil, color: Stage.learning.color, .milestone(
                number: value.streak,
                label: StatsKitStrings.Statistics.Share.streak(value.streak),
            )))
        } else if mastered >= 10 {
            cards.append(card("mastered", caption: range, color: Stage.mastered.color, .milestone(
                number: mastered,
                label: StatsKitStrings.Statistics.Metric.mastered,
            )))
        } else if reviewed >= 20 {
            cards.append(card("reviewed", caption: range, color: Stage.learning.color, .milestone(
                number: reviewed,
                label: StatsKitStrings.Statistics.Metric.reviewed,
            )))
        } else if value.wordCount >= 25 {
            cards.append(card(
                "words",
                caption: StatsKitStrings.Statistics.AllTime.header,
                color: Stage.new.color,
                .milestone(number: value.wordCount, label: StatsKitStrings.Statistics.AllTime.words),
            ))
        }
        return cards
    }

}
