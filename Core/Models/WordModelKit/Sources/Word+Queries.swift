public import Foundation
public import SQLiteData

extension Word {
    public static var library: Where<Word> {
        #if os(watchOS)
        let hidden = PackVisibility.where { !$0.show }.exists()
        #else
        let hidden = AppSettings.find().where { !$0.showPackWords }.exists()
        #endif
        return Self.where { $0.packID.is(nil) || !hidden }
    }

    public static func practiceScope(packIDs: Set<UUID>) -> Where<Word> {
        guard !packIDs.isEmpty else {
            return Self.library
        }
        let ids = packIDs.map(Optional.some)
        return Self.where { $0.packID.in(ids) }
    }

    public static func practice(in language: Locale.Language, packIDs: Set<UUID> = []) -> Where<Word> {
        let scope = Self.practiceScope(packIDs: packIDs).where { !$0.isArchived }
        guard packIDs.isEmpty else {
            return scope
        }
        return scope.where { $0.sourceLanguage.eq(language) }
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
        Self.where { $0.sourceLanguage.eq(language) && !$0.isArchived }
    }

    /// Active words of one stage, as `Memory.stage` defines it, filtered in SQL.
    public static func active(in language: Locale.Language, stage: Stage) -> Where<Word> {
        Self.filtered(Self.active(in: language), stage: stage)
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
