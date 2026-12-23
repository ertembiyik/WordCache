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

    struct Request {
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

    private enum Phase {
        case idle
        case typing(Request)
        case translating(Request)
    }

    private(set) var learnedLanguage: Locale.Language
    private(set) var translationLanguage: Locale.Language
    private(set) var isReversed = false
    private var input = ""
    private var output = ""
    private var generatedField: CaptureField?
    private(set) var suggestion: Suggestion?
    private var configurations = [LanguagePair: TranslationSession.Configuration]()
    private var phase = Phase.idle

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

    var primaryAction: PrimaryAction {
        switch self.phase {
        case .translating(let request) where request.mode == .fill:
            return .translating
        case .typing(let request) where request.mode == .fill:
            return .translate(field: request.field)
        case .idle, .typing, .translating:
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
        guard case .typing(let request) = self.phase else {
            return nil
        }

        return request.id
    }

    var request: Request? {
        guard case .translating(let request) = self.phase else {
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
        self.suggestion = nil
        let source: CaptureField =
            switch self.phase {
            case .typing(let request), .translating(let request):
                request.field
            case .idle:
                self.generatedField?.other ?? (self.input.trimmed.isEmpty ? .output : .input)
            }
        if let generatedField = self.generatedField {
            self[generatedField] = ""
            self.generatedField = nil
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
        self.generatedField = self.generatedField?.other
        if let suggestion = self.suggestion {
            self.suggestion = Suggestion(field: suggestion.field.other, text: suggestion.text)
        }
        switch self.phase {
        case .idle:
            break
        case .typing(let request), .translating(let request):
            self.translate(from: request.field.other, automatic: request.isAutomatic, mode: request.mode)
        }
    }

    mutating func edit(_ text: String, in field: CaptureField, automatic: Bool = true) {
        self[field] = text
        self.suggestion = nil

        let isNowEmpty = text.trimmed.isEmpty
        let otherIsEmpty = self[field.other].trimmed.isEmpty
        let otherWasGenerated = self.generatedField == field.other

        if otherWasGenerated {
            self[field.other] = ""
            self.generatedField = nil
        } else if self.generatedField == field {
            self.generatedField = nil
        }

        if otherIsEmpty || otherWasGenerated {
            self.translate(from: field, automatic: automatic, mode: .fill)
        } else if !isNowEmpty {
            // Both fields hold user-authored text: suggest the other side quietly without blocking or overwriting.
            self.translate(from: field, automatic: automatic, mode: .suggest)
        } else {
            self.phase = .idle
        }
    }

    mutating func applySuggestion() -> Bool {
        guard let suggestion = self.suggestion else {
            return false
        }
        self[suggestion.field] = suggestion.text
        self.generatedField = suggestion.field
        self.suggestion = nil
        self.phase = .idle
        return true
    }

    mutating func translate(from field: CaptureField, automatic: Bool = false, mode: Request.Mode = .fill) {
        let text = self[field].trimmed
        guard !text.isEmpty else {
            self.phase = .idle
            return
        }

        let source = self.language(for: field)
        let target = self.language(for: field.other)
        let configuration = self.nextConfiguration(source: source, target: target)
        let request = Request(field: field, text: text, isAutomatic: automatic, mode: mode, configuration: configuration)
        self.phase = automatic ? .typing(request) : .translating(request)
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
        guard case .typing(let request) = self.phase, request.id == id else {
            return
        }
        self.phase = .translating(request)
    }

    mutating func finish(_ request: Request, translation: String?) {
        guard self.request?.id == request.id else {
            return
        }
        self.phase = .idle
        guard let translation else {
            return
        }
        switch request.mode {
        case .fill:
            self[request.field.other] = translation
            self.generatedField = request.field.other
            self.suggestion = nil

        case .suggest:
            let candidate = translation.trimmed
            let existing = self[request.field.other].trimmed
            if !candidate.isEmpty, candidate.caseInsensitiveCompare(existing) != .orderedSame {
                self.suggestion = Suggestion(field: request.field.other, text: translation)
            } else {
                self.suggestion = nil
            }
        }
    }

}
