import Foundation
import Translation

enum CaptureField {
    case input
    case output

    var other: Self {
        self == .input ? .output : .input
    }
}

struct CaptureDraft {

    enum PrimaryAction: Equatable {
        case add(enabled: Bool)
        case translate(field: CaptureField)
        case translating
    }

    struct Suggestion: Equatable {
        let field: CaptureField
        let text: String
    }

    struct Request: Equatable {
        enum Mode: Equatable {
            /// Writes the translated result directly into `field.other`.
            case fill
            /// Translates quietly in the background without blocking saving or overwriting user-authored text.
            case suggest
        }

        let id = UUID()
        let field: CaptureField
        let text: String
        let isAutomatic: Bool
        let mode: Mode
        let configuration: TranslationSession.Configuration
    }

    private struct LanguagePair: Hashable {
        let source: Locale.Language
        let target: Locale.Language
    }

    private enum TranslationState: Equatable {
        case idle
        /// That field holds an untouched auto-translated result from its opposite field.
        case filled(CaptureField)
        case typing(Request)
        case translating(Request)
        case suggested(Suggestion)
    }

    private(set) var learnedLanguage: Locale.Language
    private(set) var translationLanguage: Locale.Language
    private(set) var isReversed = false
    private var input = ""
    private var output = ""
    private var configurations = [LanguagePair: TranslationSession.Configuration]()
    private var state = TranslationState.idle

    init(learnedLanguage: Locale.Language, translationLanguage: Locale.Language) {
        self.learnedLanguage = learnedLanguage
        self.translationLanguage = translationLanguage
    }

    var term: String {
        self.isReversed ? self.output : self.input
    }

    var translation: String {
        self.isReversed ? self.input : self.output
    }

    var suggestion: Suggestion? {
        guard case .suggested(let suggestion) = self.state else {
            return nil
        }

        return suggestion
    }

    var primaryAction: PrimaryAction {
        switch self.state {
        case .translating(let request) where request.mode == .fill:
            return .translating
        case .typing(let request) where request.mode == .fill:
            return .translate(field: request.field)
        case .idle, .filled, .typing, .translating, .suggested:
            let hasInput = !self.input.trimmed.isEmpty
            let hasOutput = !self.output.trimmed.isEmpty
            return switch (hasInput, hasOutput) {
            case (true, true):
                .add(enabled: true)
            case (true, false):
                .translate(field: .input)
            case (false, true):
                .translate(field: .output)
            case (false, false):
                .add(enabled: false)
            }
        }
    }

    var canAdd: Bool {
        self.primaryAction == .add(enabled: true)
    }

    var typingID: UUID? {
        guard case .typing(let request) = self.state else {
            return nil
        }

        return request.id
    }

    var request: Request? {
        guard case .translating(let request) = self.state else {
            return nil
        }

        return request
    }

    func language(for field: CaptureField) -> Locale.Language {
        (field == .input) != self.isReversed ? self.learnedLanguage : self.translationLanguage
    }

    private(set) subscript(field: CaptureField) -> String {
        get { field == .input ? self.input : self.output }
        set {
            if field == .input {
                self.input = newValue
            } else {
                self.output = newValue
            }
        }
    }

    mutating func selectInputLanguage(_ language: Locale.Language) {
        guard language != self.language(for: .input) else {
            return
        }

        if self.isReversed {
            self.translationLanguage = language
        } else {
            self.learnedLanguage = language
        }

        let source: CaptureField
        switch self.state {
        case .typing(let request), .translating(let request):
            source = request.field

        case .filled(let generated):
            self[generated] = ""
            source = generated.other

        case .idle, .suggested:
            source = self.input.trimmed.isEmpty ? .output : .input
        }

        if self[source.other].trimmed.isEmpty {
            self.translate(from: source, mode: .fill)
        } else {
            self.translate(from: source, automatic: true, mode: .suggest)
        }
    }

    mutating func swapDirection() {
        self.isReversed.toggle()
        swap(&self.input, &self.output)
        switch self.state {
        case .idle:
            break
        case .filled(let generated):
            self.state = .filled(generated.other)
        case .suggested(let suggestion):
            self.state = .suggested(Suggestion(field: suggestion.field.other, text: suggestion.text))
        case .typing(let request), .translating(let request):
            self.translate(from: request.field.other, automatic: request.isAutomatic, mode: request.mode)
        }
    }

    mutating func edit(_ text: String, in field: CaptureField, automatic: Bool = true) {
        self[field] = text
        if self.state == .filled(field.other) {
            self[field.other] = ""
        }

        if self[field.other].trimmed.isEmpty {
            self.translate(from: field, automatic: automatic, mode: .fill)
        } else if !text.trimmed.isEmpty {
            self.translate(from: field, automatic: automatic, mode: .suggest)
        } else {
            self.state = .idle
        }
    }

    mutating func applySuggestion() -> Bool {
        guard case .suggested(let suggestion) = self.state else {
            return false
        }
        self[suggestion.field] = suggestion.text
        self.state = .idle
        return true
    }

    mutating func translate(from field: CaptureField, automatic: Bool = false, mode: Request.Mode = .fill) {
        let text = self[field].trimmed
        guard !text.isEmpty else {
            self.state = .idle
            return
        }

        let source = self.language(for: field)
        let target = self.language(for: field.other)
        let configuration = self.nextConfiguration(source: source, target: target)
        let request = Request(field: field, text: text, isAutomatic: automatic, mode: mode, configuration: configuration)
        self.state = automatic ? .typing(request) : .translating(request)
    }

    private mutating func nextConfiguration(source: Locale.Language,
                                            target: Locale.Language) -> TranslationSession.Configuration {
        let pair = LanguagePair(source: source, target: target)
        if var existing = self.configurations[pair] {
            existing.invalidate()
            self.configurations[pair] = existing
            return existing
        }
        let fresh = TranslationSession.Configuration(source: source, target: target)
        self.configurations[pair] = fresh
        return fresh
    }

    mutating func typingPaused(id: UUID) {
        guard case .typing(let request) = self.state, request.id == id else {
            return
        }
        self.state = .translating(request)
    }

    mutating func finish(_ request: Request, translation: String?) {
        guard self.request?.id == request.id else {
            return
        }
        guard let translation else {
            self.state = .idle
            return
        }
        switch request.mode {
        case .fill:
            self[request.field.other] = translation
            self.state = .filled(request.field.other)

        case .suggest:
            let candidate = translation.trimmed
            let existing = self[request.field.other].trimmed
            if !candidate.isEmpty, candidate.caseInsensitiveCompare(existing) != .orderedSame {
                self.state = .suggested(Suggestion(field: request.field.other, text: translation))
            } else {
                self.state = .idle
            }
        }
    }

}
