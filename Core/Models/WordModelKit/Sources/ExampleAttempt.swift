public import SQLiteData

@Table("exampleAttempts")
public struct ExampleAttempt: Sendable {
    public enum State: String, QueryBindable, Sendable {
        case failed
        case retry
        case finished
    }

    @Column(primaryKey: true) public let wordID: Word.ID
    public var state: State

    public init(wordID: Word.ID, state: State) {
        self.wordID = wordID
        self.state = state
    }
}
