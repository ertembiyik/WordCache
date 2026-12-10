import Foundation

/// Why a tool call didn't do what was asked, said so that the model calling it knows what to do next.
/// For the model, in English like the tool descriptions, so not localized.
enum WordToolError: LocalizedError, Equatable {
    case emptyTerm
    case unknownLanguage(String)
    case alreadySaved(term: String, id: String)
    case translationUnavailable(from: String, to: String)
    case invalidWordID(String)
    case wordNotFound(String)
    case wordArchived(String)
    case invalidArgument(name: String, expected: String)

    var errorDescription: String? {
        switch self {
        case .emptyTerm:
            "`term` is empty. Pass the word or phrase to save."

        case .unknownLanguage(let code):
            "\"\(code)\" is not a language code. Pass a BCP 47 code such as \"de\", \"es\" or \"pt-BR\"."

        case .alreadySaved(let term, let id):
            "\"\(term)\" is already saved (id \(id)). Nothing was added. "
                + "Use wordcache_search_words to see it, or wordcache_record_review to record a review of it."

        case .translationUnavailable(let from, let to):
            "This Mac has no on-device translation from \(from) to \(to) installed, so the word was not added. "
                + "Call wordcache_add_word again with `translation` set. "
                + "wordcache_list_languages shows which languages translate on device."

        case .invalidWordID(let id):
            "\"\(id)\" is not a word id. Pass the `id` of a word from wordcache_search_words or wordcache_list_due_words."

        case .wordNotFound(let id):
            "No word has the id \(id). It may have been deleted. Find the word again with wordcache_search_words."

        case .wordArchived(let id):
            "The word \(id) is archived, so it is out of practice and can't be reviewed. "
                + "The person can restore it in WordCache under Archived."

        case .invalidArgument(let name, let expected):
            "`\(name)` must be \(expected)."
        }
    }
}
