/// What the tools answer with, besides a word or a page of words.
enum WordToolOutputs {

    struct DueWords: Codable, Equatable, Sendable {

        let language: String

        /// Studied words whose review falls due by the end of today, most overdue first.
        let due: WordPage

        /// Words never practised yet; a session introduces some of them each day.
        let newWordsWaiting: Int

        enum CodingKeys: String, CodingKey {
            case language
            case due
            case newWordsWaiting = "new_words_waiting"
        }

    }

    struct Review: Codable, Equatable, Sendable {

        let word: WordRecord

        /// "remembered" or "forgot", as recorded.
        let result: String

    }

    struct Statistics: Codable, Equatable, Sendable {

        struct Period: Codable, Equatable, Sendable {

            /// "week", "month" or "year"; each ends today.
            let name: String

            let added: Int

            let reviews: Int

            let mastered: Int

        }

        struct Stages: Codable, Equatable, Sendable {

            let new: Int

            let learning: Int

            let mastered: Int

        }

        let language: String

        let period: Period

        /// Words in practice now, by stage; archived words are left out.
        let stages: Stages

        let archived: Int

        let dueNow: Int

        let reviewsAllTime: Int

        /// The share of all reviews answered "remembered", 0...1; nil before the first review.
        let rememberedRate: Double?

        /// Days in a row with a review, counted back from today, or from yesterday while today is still open.
        let streakDays: Int

        enum CodingKeys: String, CodingKey {
            case language
            case period
            case stages
            case archived
            case dueNow = "due_now"
            case reviewsAllTime = "reviews_all_time"
            case rememberedRate = "remembered_rate"
            case streakDays = "streak_days"
        }

    }

}
