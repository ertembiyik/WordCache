public import SQLiteData

/// The answer to "did you remember it?". Raw values follow FSRS ratings.
public enum Grade: Int, QueryBindable, Sendable {
    case forgot = 1
    case remembered = 3
}
