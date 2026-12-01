import ComponentKit
import Foundation
import LearningKit
public import SwiftUI
import Translation
import WordModelKit

/// Add words fast: type or hold the microphone and say one, check the translation, Add, and go on to the next.
public struct CaptureView: View {

    @State private var model: CaptureModel

    @State private var languages = [Locale.Language]()

    @FocusState private var focusedField: CaptureField?

    @Environment(\.dismiss) private var dismiss

    private let startsListening: Bool

    /// `startsListening` opens the sheet already listening, for the Add Word shortcut.
    public init(learnedLanguage: Locale.Language, translationLanguage: Locale.Language, startsListening: Bool = false) {
        self._model = State(initialValue: CaptureModel(
            learnedLanguage: learnedLanguage,
            translationLanguage: translationLanguage,
        ))
        self.startsListening = startsListening
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer(minLength: 0)

                InputField(model: self.model, focusedField: self.$focusedField)

                TranslationCard(model: self.model, focusedField: self.$focusedField)

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    HoldToSpeakButton(listening: self.model.listening) {
                        self.focusedField = nil
                        self.model.startListening()
                    } onFinish: {
                        self.model.stopListening()
                    } onCancel: {
                        self.model.cancelListening()
                    }

                    Button(CaptureKitStrings.Capture.add) {
                        self.model.add()
                    }
                    .buttonStyle(.primary)
                    .disabled(!self.model.canAdd)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .shake(attempts: self.model.failedAttempts)
            .overlay(alignment: .top) {
                AddedToast(word: self.model.lastAdded)
            }
            .animation(.spring(duration: 0.35), value: self.model.lastAdded?.id)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    LanguageBar(model: self.model, languages: self.languages)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        self.model.cancelListening()
                        self.dismiss()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .translationTask(self.model.translationRequest) { session in
                await self.model.translate(using: session)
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
            .onChange(of: self.model.lastAdded?.id) {
                self.focusedField = .input
            }
            .onChange(of: self.model.failedTranslations) {
                self.focusedField = .output
            }
            .errorAlert(self.$model.error)
        }
    }

}

private struct InputField: View {

    @Bindable var model: CaptureModel

    @FocusState.Binding var focusedField: CaptureField?

    var body: some View {
        VStack(spacing: 8) {
            TextField(
                self.model.isReversed
                    ? CaptureKitStrings.Capture.translationPlaceholder
                    : CaptureKitStrings.Capture.wordPlaceholder,
                text: self.$model.input,
                axis: .vertical,
            )
            .font(.system(size: 40, weight: .bold, design: .rounded))
            .multilineTextAlignment(.center)
            .lineLimit(1...3)
            .minimumScaleFactor(0.5)
            .textInputAutocapitalization(.never)
            .submitLabel(.go)
            .focused(self.$focusedField, equals: .input)
            .onSubmit {
                self.model.requestTranslation()
            }
            .onChange(of: self.model.input) { oldValue, newValue in
                // A vertical field takes Return as a newline; treat it as Go.
                guard newValue.hasSuffix("\n") else {
                    return
                }

                self.model.input = oldValue
                self.model.requestTranslation()
            }

            ListeningStatus(listening: self.model.listening)
        }
    }

}

private struct ListeningStatus: View {

    let listening: CaptureModel.Listening

    var body: some View {
        Group {
            switch self.listening {
            case .idle:
                Text(CaptureKitStrings.Capture.hint)
            case .preparing:
                Text(CaptureKitStrings.Capture.preparing)
            case .listening:
                Label(CaptureKitStrings.Capture.listening, systemImage: "waveform")
                    .symbolEffect(.variableColor.iterative, isActive: true)
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .contentTransition(.opacity)
        .animation(.default, value: self.listening)
    }

}

private struct TranslationCard: View {

    @Bindable var model: CaptureModel

    @FocusState.Binding var focusedField: CaptureField?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Row(text: self.model.input, language: self.model.inputLanguage, model: self.model)

            Divider()
                .padding(.leading, 16)

            HStack(spacing: 12) {
                TextField(CaptureKitStrings.Capture.translationPlaceholder, text: self.$model.output, axis: .vertical)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1...4)
                    .focused(self.$focusedField, equals: .output)
                    .overlay(alignment: .leading) {
                        if self.model.isTranslating {
                            ProgressView()
                        }
                    }

                SpeakerButton(text: self.model.output, language: self.model.outputLanguage, model: self.model)
            }
            .padding(16)
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
        .opacity(self.model.input.trimmed.isEmpty && self.model.output.trimmed.isEmpty ? 0.5 : 1)
    }

    private struct Row: View {

        let text: String

        let language: Locale.Language

        let model: CaptureModel

        var body: some View {
            HStack(spacing: 12) {
                Text(self.text.isEmpty ? " " : self.text)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                SpeakerButton(text: self.text, language: self.language, model: self.model)
            }
            .padding(16)
        }

    }

}

private struct SpeakerButton: View {

    let text: String

    let language: Locale.Language

    let model: CaptureModel

    var body: some View {
        Button {
            self.model.pronounce(self.text, language: self.language)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.borderless)
        .disabled(self.text.trimmed.isEmpty)
        .accessibilityLabel(CaptureKitStrings.Capture.pronounce)
    }

}

private struct LanguageBar: View {

    let model: CaptureModel

    let languages: [Locale.Language]

    var body: some View {
        HStack(spacing: 8) {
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
                    .fontWeight(.semibold)
            }

            Button {
                self.model.swapDirection()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
            }
            .accessibilityLabel(CaptureKitStrings.Capture.swap)

            Text(self.model.outputLanguage.titleWithFlag)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .lineLimit(1)
    }

}

private struct AddedToast: View {

    let word: Word?

    var body: some View {
        if let word = self.word {
            Label(CaptureKitStrings.Capture.added(word.term), systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
                .id(word.id)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityAddTraits(.updatesFrequently)
        }
    }

}

enum CaptureField: Hashable {
    case input
    case output
}
