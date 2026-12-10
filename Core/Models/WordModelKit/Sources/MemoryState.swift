public import SQLiteData

/// Mirrors FSRS's card states; the raw values are stored.
public enum MemoryState: Int, QueryBindable, Sendable {
    case new = 0
    case learning = 1
    case review = 2
    case relearning = 3
}
