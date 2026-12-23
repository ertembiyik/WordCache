import ComponentKit
import Foundation
import LearningKit
public import SwiftUI
import Translation
import WordModelKit

public struct CaptureView: View {

    @State private var model: CaptureModel

    @State private var languages = [Locale.Language]()

    #if os(iOS)
    @State private var focusedField: CaptureField?
    #else
    @FocusState private var focusedField: CaptureField?
    #endif

    /// The height between the bars; the fields centre in it and scroll when they need more.
    @State private var fieldsHeight: CGFloat = 0

    @Environment(\.dismiss) private var dismiss

    private let startsListening: Bool

    /// `startsListening` opens the sheet already listening, for the Add a Word shortcut.
    public init(learnedLanguage: Locale.Language, translationLanguage: Locale.Language, startsListening: Bool = false) {
        self._model = State(initialValue: CaptureModel(
            learnedLanguage: learnedLanguage,
            translationLanguage: translationLanguage,
        ))
        self.startsListening = startsListening
    }

    public var body: some View {
        let request = self.model.draft.request
        let typingID = self.model.draft.typingID
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)

                    VStack(spacing: 20) {
                        self.row(.input)

                        Button {
                            self.model.swapDirection()
                        } label: {
                            Image(systemName: "arrow.swap")
                                .font(.system(size: 18, design: .rounded))
                                .foregroundStyle(.foreground)
                                .rotation3DEffect(.degrees(self.model.draft.isReversed ? 180 : 0), axis: (x: 1, y: 0, z: 0))
                        }
                        .buttonStyle(.glass)
                        .accessibilityLabel(CaptureKitStrings.Capture.swap)

                        self.row(.output)
                    }
                    .shake(attempts: self.model.failedAttempts)

                    // Lifts the fields above the middle, and gives way first when the keyboard leaves little height.
                    Spacer(minLength: 0)
                        .frame(maxHeight: 52)
                        .layoutPriority(1)

                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: self.fieldsHeight)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                self.fieldsHeight = height
            }
            .animation(.spring(duration: 0.25, bounce: 0), value: self.model.suggestion)
            .translationTask(request?.configuration) { session in
                if let request, let field = await self.model.translate(request, using: session) {
                    self.focusedField = field
                }
            }
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarLeading) {
                    self.languageMenu
                }
                #endif
                ToolbarItem(placement: .sheetClose) {
                    Button(role: .close) {
                        self.model.cancelListening()
                        self.dismiss()
                    }
                }
            }
            #if os(macOS)
            // A Mac sheet has no bar for it.
            .safeAreaInset(edge: .top, spacing: 0) {
                self.languageMenu
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
            }
            #endif
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 12) {
                    HoldToSpeakButton(listening: self.model.listening) {
                        self.model.startListening(in: self.focusedField ?? .input)
                    } onFinish: {
                        self.model.stopListening()
                    } onCancel: {
                        self.model.cancelListening()
                    }

                    if self.model.listening == .idle {
                        let action = self.model.primaryAction
                        Button {
                            self.model.performPrimaryAction()
                        } label: {
                            switch action {
                            case .translating:
                                ProgressView()
                                    .tint(Color.systemBackground)

                            case .translate:
                                Text(CaptureKitStrings.Capture.translate)

                            case .add:
                                Text(CaptureKitStrings.Capture.add)
                            }
                        }
                        .buttonStyle(.primary)
                        .disabled(action == .add(enabled: false) || action == .translating)
                        .transition(.blurReplace)
                    } else {
                        VoiceBar(model: self.model)
                            .transition(.blurReplace)
                    }
                }
                .animation(.spring(duration: 0.3, bounce: 0), value: self.model.listening == .idle)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
            }
            .task {
                self.languages = await SupportedLanguages.load()
            }
            .onFirstAppear {
                if self.startsListening {
                    self.model.startListening(in: self.focusedField ?? .input)
                } else {
                    self.focusedField = .input
                }
            }
            .task(id: typingID) {
                guard let typingID else {
                    return
                }
                do {
                    try await Task.sleep(for: .milliseconds(400))
                } catch {
                    return
                }
                self.model.typingPaused(id: typingID)
            }
            .onDisappear {
                self.model.cancelListening()
            }
            .onChange(of: self.model.lastAdded?.id) {
                self.dismiss()
            }
            .errorAlert(self.$model.error)
        }
        #if os(macOS)
        // A Mac sheet takes the size of its content, and this content has none of its own.
        .frame(width: 480, height: 420)
        #endif
    }

    private func row(_ field: CaptureField) -> some View {
        let suggestion = self.model.suggestion?.field == field ? self.model.suggestion : nil
        return VStack(spacing: 10) {
            if field == .input, let suggestion {
                self.suggestionChip(suggestion)
            }

            LanguageInputRow(
                text: Binding(
                    get: { self.model.text(in: field) },
                    set: { self.model.edit($0, in: field) },
                ),
                placeholder: (field == .input) != self.model.draft.isReversed
                    ? CaptureKitStrings.Capture.wordPlaceholder
                    : CaptureKitStrings.Capture.translationPlaceholder,
                language: self.model.draft.language(for: field),
                field: field,
                focusedField: self.$focusedField,
            ) {
                self.model.commit(field)
            }

            if field == .output, let suggestion {
                self.suggestionChip(suggestion)
            }
        }
    }

    private func suggestionChip(_ suggestion: CaptureDraft.Suggestion) -> some View {
        Button {
            self.model.applySuggestion()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "translate")
                    .foregroundStyle(.tint)
                Text(suggestion.text)
                    .lineLimit(1)
            }
            .font(.system(.subheadline, design: .rounded, weight: .medium))
        }
        .buttonStyle(.glass)
        .controlSize(.small)
        .accessibilityLabel(CaptureKitStrings.Capture.translate)
        .accessibilityValue(suggestion.text)
        .transition(.blurReplace)
    }

    private var languageMenu: some View {
        Menu {
            LanguagePicker(
                languages: self.languages.filter { $0.id != self.model.draft.language(for: .output).id },
                selection: Binding {
                    self.model.draft.language(for: .input)
                } set: { language in
                    self.model.selectInputLanguage(language)
                },
            ) {
                EmptyView()
            }
        } label: {
            Text(self.model.draft.language(for: .input).titleWithFlag)
                .font(.system(size: 18, design: .rounded))
                .foregroundStyle(.foreground)
        }
    }

}

private struct LanguageInputRow: View {

    @Binding var text: String

    let placeholder: String

    let language: Locale.Language

    let field: CaptureField

    #if os(iOS)
    @Binding var focusedField: CaptureField?
    #else
    @FocusState.Binding var focusedField: CaptureField?
    #endif

    let onCommit: () -> Void

    @State private var width: CGFloat = 0

    private static let largestSize: CGFloat = 44

    /// Below this a long entry wraps onto more lines instead of shrinking further.
    private static let smallestSize: CGFloat = 24

    var body: some View {
        self.editor
            .containerRelativeFrame(.horizontal, alignment: .center) { length, _ in
                length * 0.7
            }
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                self.width = width
            }
            .animation(.snappy(duration: 0.15), value: self.fontSize)
    }

    private var editor: some View {
        #if os(iOS)
        LanguageEditor(
            text: self.$text,
            focusedField: self.$focusedField,
            field: self.field,
            language: self.language,
            fontSize: self.fontSize,
            placeholder: self.placeholder,
            onCommit: self.onCommit,
        )
        .overlay {
            if self.text.isEmpty {
                Text(self.placeholder)
                    .font(.system(size: self.fontSize, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(Self.smallestSize / Self.largestSize)
                    .foregroundStyle(.placeholder)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        #else
        TextField(self.placeholder, text: self.$text, axis: .vertical)
            .lineLimit(1...4)
            .multilineTextAlignment(.center)
            .font(.system(size: self.fontSize, weight: .bold, design: .rounded))
            .textFieldStyle(.plain)
            .submitLabel(.done)
            .focused(self.$focusedField, equals: self.field)
            .onChange(of: self.text) { _, text in
                guard text.contains("\n") else {
                    return
                }
                self.text = text.replacing("\n", with: "")
                self.onCommit()
            }
        #endif
    }

    /// The largest size at which the entry fits on one line, down to `smallestSize`.
    private var fontSize: CGFloat {
        guard self.width > 0, !self.text.isEmpty else {
            return Self.largestSize
        }

        let needed = RoundedBoldText.width(of: self.text, size: Self.largestSize)
        guard needed > self.width else {
            return Self.largestSize
        }

        return max(Self.smallestSize, (Self.largestSize * self.width / needed).rounded(.down))
    }

}
