public import Foundation
public import SQLiteData

extension Word {

    /// Words being learned in a language (not archived), newest first.
    public static func active(in language: Locale.Language) -> Where<Word> {
        Self.where { $0.sourceLanguage.eq(language) && !$0.isArchived }
    }

    public static func archived(in language: Locale.Language) -> Where<Word> {
        Self.where { $0.sourceLanguage.eq(language) && $0.isArchived }
    }

    /// Studied words whose review is due by `date`, most overdue first.
    public static func due(in language: Locale.Language, by date: Date) -> Where<Word> {
        Self.active(in: language)
            .where { $0.memory.state.neq(MemoryState.new) && $0.memory.dueAt.lte(Date.SecondsRepresentation(queryOutput: date)) }
    }

    /// Words never studied, oldest first, so they're introduced in the order they were added.
    public static func unstudied(in language: Locale.Language) -> Where<Word> {
        Self.active(in: language)
            .where { $0.memory.state.eq(MemoryState.new) }
    }

}

extension Review {

    /// Reviews of words that were new at the time: how many new words were introduced since `date`.
    public static func introductions(since date: Date) -> Where<Review> {
        Self.where {
            $0.stateBefore.eq(MemoryState.new) && $0.reviewedAt.gte(Date.SecondsRepresentation(queryOutput: date))
        }
    }

}
