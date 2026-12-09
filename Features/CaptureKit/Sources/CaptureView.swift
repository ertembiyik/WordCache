import ComponentKit
import Foundation
import LearningKit
public import SwiftUI
import Translation
import WordModelKit

/// Add a word: type it (or hold the microphone and say it), Return translates it on-device, then Add new Word.
public struct CaptureView: View {

    @State private var model: CaptureModel

    @State private var languages = [Locale.Language]()

    @FocusState private var focusedField: CaptureField?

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
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 20) {
                    LanguageInputRow(
                        text: self.$model.input,
                        placeholder: self.model.isReversed
                            ? CaptureKitStrings.Capture.translationPlaceholder
                            : CaptureKitStrings.Capture.wordPlaceholder,
                        field: .input,
                        focusedField: self.$focusedField,
                    ) {
                        self.model.requestTranslation()
                    }

                    Button {
                        self.model.swapDirection()
                    } label: {
                        Image(systemName: "arrow.swap")
                            .font(.system(size: 18, design: .rounded))
                            .foregroundStyle(.foreground)
                            .rotation3DEffect(.degrees(self.model.isReversed ? 180 : 0), axis: (x: 1, y: 0, z: 0))
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel(CaptureKitStrings.Capture.swap)

                    LanguageInputRow(
                        text: self.$model.output,
                        placeholder: self.model.isReversed
                            ? CaptureKitStrings.Capture.wordPlaceholder
                            : CaptureKitStrings.Capture.translationPlaceholder,
                        field: .output,
                        focusedField: self.$focusedField,
                    ) {
                        self.model.commitOutput()
                    }
                }
                .shake(attempts: self.model.failedAttempts)
                .padding(.vertical, 20)
                .padding(.bottom, 52)

                Spacer()
            }
            .translationTask(self.model.translationRequest) { session in
                await self.model.translate(using: session)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        LanguagePicker(
                            languages: self.languages.filter { $0.id != self.model.outputLanguage.id },
                            selection: Binding {
                                self.model.inputLanguage
                            } set: { language in
                                self.model.selectInputLanguage(language)
                            },
                        ) {
                            EmptyView()
                        }
                    } label: {
                        Text(self.model.inputLanguage.titleWithFlag)
                            .font(.system(size: 18, design: .rounded))
                            .foregroundStyle(.foreground)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) {
                        self.model.cancelListening()
                        self.dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 12) {
                    HoldToSpeakButton(listening: self.model.listening) {
                        self.focusedField = nil
                        self.model.startListening()
                    } onFinish: {
                        self.model.stopListening()
                    } onCancel: {
                        self.model.cancelListening()
                    }

                    if self.model.listening == .idle {
                        Button {
                            self.model.add()
                        } label: {
                            if self.model.isTranslating {
                                ProgressView()
                                    .tint(Color(uiColor: .systemBackground))
                            } else {
                                Text(CaptureKitStrings.Capture.add)
                            }
                        }
                        .buttonStyle(.primary)
                        .disabled(!self.model.canAdd)
                        .transition(.blurReplace)
                    } else {
                        VoiceBar(levels: self.model.levels)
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
                    self.model.startListening()
                } else {
                    self.focusedField = .input
                }
            }
            .task(id: self.model.input) {
                // Translate once typing pauses, not on every keystroke.
                do {
                    try await Task.sleep(for: .milliseconds(400))
                } catch {
                    return
                }
                self.model.translateTypedText()
            }
            .onChange(of: self.model.failedTranslations) {
                self.focusedField = .output
            }
            .onChange(of: self.model.lastAdded?.id) {
                self.dismiss()
            }
            .errorAlert(self.$model.error)
        }
    }

}

private struct LanguageInputRow: View {

    @Binding var text: String

    let placeholder: String

    let field: CaptureField

    @FocusState.Binding var focusedField: CaptureField?

    let onCommit: () -> Void

    var body: some View {
        TextField(self.placeholder, text: self.$text)
            .onSubmit(self.onCommit)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.01)
            .font(.system(size: 44, weight: .bold, design: .rounded))
            .foregroundStyle(.primary)
            .tint(.primary)
            .textInputAutocapitalization(.never)
            .focused(self.$focusedField, equals: self.field)
            .containerRelativeFrame(.horizontal, alignment: .center) { length, _ in
                length * 0.7
            }
    }

}

enum CaptureField: Hashable {
    case input
    case output
}
