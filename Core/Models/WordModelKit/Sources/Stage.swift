/// What a person sees: a word they haven't studied, one they're learning, and one they know.
public enum Stage: Int, CaseIterable, Hashable, Sendable {
    case new
    case learning
    case mastered
}
