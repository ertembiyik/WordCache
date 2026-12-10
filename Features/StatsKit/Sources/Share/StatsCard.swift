import Foundation

/// What a shareable statistics card says: one language over one period, with the all-time totals.
struct StatsCard: Equatable {

    enum Style: CaseIterable, Identifiable {
        case indexCard
        case tiles
        case receipt

        var id: Self {
            self
        }
    }

    let language: Locale.Language

    /// "Last 7 days"
    let range: String

    let added: Int

    let reviewed: Int

    let mastered: Int

    let words: Int

    /// The share of all answers where the word was remembered; nil before the first review.
    let remembered: Double?

    /// Reviews in each day or month of the period, oldest first.
    let activity: [Int]

    let date: Date

    var rememberedText: String? {
        self.remembered?.formatted(.percent.precision(.fractionLength(0)))
    }

}
