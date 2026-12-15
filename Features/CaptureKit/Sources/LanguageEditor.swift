#if os(iOS)
import SwiftUI
import UIKit

struct LanguageEditor: UIViewRepresentable {
    @Binding var text: String
    @Binding var focusedField: CaptureField?

    let field: CaptureField
    let language: Locale.Language
    let fontSize: CGFloat
    let placeholder: String
    let onCommit: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(editor: self)
    }

    func makeUIView(context: Context) -> TextView {
        let view = TextView()
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.textAlignment = .center
        view.textColor = .label
        view.tintColor = .label
        view.autocapitalizationType = .none
        view.returnKeyType = .done
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: TextView, context: Context) {
        context.coordinator.editor = self
        view.accessibilityLabel = self.placeholder
        if view.font?.pointSize != self.fontSize {
            view.font = RoundedBoldText.font(size: self.fontSize)
        }
        if view.text != self.text, view.markedTextRange == nil {
            view.text = self.text
        }
        view.updateKeyboard(language: self.language, focused: self.focusedField == self.field)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TextView, context _: Context) -> CGSize? {
        guard let width = proposal.width, let font = uiView.font else {
            return nil
        }
        let size = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: ceil(min(max(size.height, font.lineHeight), font.lineHeight * 4)))
    }

    final class TextView: UITextView {
        private var language: Locale.Language?
        private var wantsFocus = false

        override var textInputMode: UITextInputMode? {
            guard let language = self.language else {
                return super.textInputMode
            }

            let modes = UITextInputMode.activeInputModes
            let match = language.preferredKeyboard(in: modes.compactMap(\.primaryLanguage))
            return modes.first { $0.primaryLanguage != nil && $0.primaryLanguage == match } ?? super.textInputMode
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if self.window != nil, self.wantsFocus {
                self.becomeFirstResponder()
            }
        }

        func updateKeyboard(language: Locale.Language, focused: Bool) {
            let changed = self.language != language
            self.language = language
            self.wantsFocus = focused
            guard focused, self.window != nil, changed || !self.isFirstResponder else {
                return
            }

            // UIKit selects the responder's preferred input mode on focus, including after a language swap.
            let delegate = self.delegate
            self.delegate = nil
            if self.isFirstResponder {
                self.resignFirstResponder()
            }
            self.becomeFirstResponder()
            self.delegate = delegate
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var editor: LanguageEditor

        init(editor: LanguageEditor) {
            self.editor = editor
        }

        func textViewDidBeginEditing(_: UITextView) {
            self.editor.focusedField = self.editor.field
        }

        func textViewDidEndEditing(_: UITextView) {
            if self.editor.focusedField == self.editor.field {
                self.editor.focusedField = nil
            }
        }

        func textViewDidChange(_ textView: UITextView) {
            guard textView.markedTextRange == nil else {
                return
            }
            self.editor.text = textView.text
        }

        func textView(_: UITextView, shouldChangeTextInRanges _: [NSValue], replacementText text: String) -> Bool {
            guard text == "\n" else {
                return true
            }
            self.editor.onCommit()
            return false
        }
    }
}

extension Locale.Language {
    func preferredKeyboard(in identifiers: [String]) -> String? {
        let languages = identifiers.map { Locale.Language(identifier: $0) }
        let index = languages.firstIndex { $0.maximalIdentifier == self.maximalIdentifier }
            ?? languages.firstIndex { $0.languageCode == self.languageCode && $0.script == self.script }
            ?? languages.firstIndex { $0.languageCode == self.languageCode }
        return index.map { identifiers[$0] }
    }
}
#endif
