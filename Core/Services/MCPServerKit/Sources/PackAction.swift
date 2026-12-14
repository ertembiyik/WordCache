public enum PackAction: Sendable {
    public typealias Confirmation = @MainActor @Sendable (Self) async -> Bool

    case remove(title: String, count: Int)
    case delete(title: String, words: Int)
    case share(title: String)
}
