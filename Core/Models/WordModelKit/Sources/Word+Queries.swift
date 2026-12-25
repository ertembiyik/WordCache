public import Foundation
public import SQLiteData

extension Word {
    public static func practiceScope(in language: Locale.Language, packIDs: Set<UUID> = []) -> Where<Word> {
        guard !packIDs.isEmpty else {
            return Self.where { $0.sourceLanguage.eq(language) }
        }
        let ids = packIDs.map(Optional.some)
        return Self.where { $0.packID.in(ids) }
    }

    /// `eq(false)`, as everywhere a language's words are read: SQLite can't use `words_due` for `NOT "isArchived"`.
    public static func practice(in language: Locale.Language, packIDs: Set<UUID> = []) -> Where<Word> {
        Self.practiceScope(in: language, packIDs: packIDs).where { $0.isArchived.eq(false) }
    }

    public static func filtered(_ active: Where<Word>, stage: Stage?) -> Where<Word> {
        guard let stage else {
            return active
        }
        switch stage {
        case .new:
            return active.where { $0.memory.state.eq(MemoryState.new) }

        case .learning:
            return active.where {
                $0.memory.state.neq(MemoryState.new)
                    && ($0.memory.state.neq(MemoryState.review) || $0.memory.stability.lt(Memory.masteredStability))
            }

        case .mastered:
            return active.where {
                $0.memory.state.eq(MemoryState.review) && $0.memory.stability.gte(Memory.masteredStability)
            }
        }
    }

    /// Words being learned in a language (not archived), newest first.
    public static func active(in language: Locale.Language) -> Where<Word> {
        Self.where { $0.sourceLanguage.eq(language) && $0.isArchived.eq(false) }
    }

    /// Active words of one stage, as `Memory.stage` defines it, filtered in SQL.
    public static func active(in language: Locale.Language, stage: Stage) -> Where<Word> {
        Self.filtered(Self.active(in: language), stage: stage)
    }

    public static func archived(in language: Locale.Language) -> Where<Word> {
        Self.where { $0.sourceLanguage.eq(language) && $0.isArchived.eq(true) }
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

    /// Reviews of `words` that were new at the time: how many of them were introduced since `date`.
    /// `exists` lets SQLite start from the few recent reviews; `in` would read every review the words ever had.
    public static func introductions(of words: Where<Word>, since date: Date) -> Where<Review> {
        Self.where { review in
            review.stateBefore.eq(MemoryState.new)
                && review.reviewedAt.gte(Date.SecondsRepresentation(queryOutput: date))
                && words.where { $0.id.eq(review.wordID) }.exists()
        }
    }

}
