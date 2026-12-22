#if os(iOS)
import ObjectiveC
import SwiftMacros
import SwiftUI
import UIKit
import WordModelKit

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
        private static let installAdditionalLocales: Void = {
            KeyboardInputMode.installAdditionalLocalesOverride(on: TextView.self)
        }()

        private var language: Locale.Language?
        private var wantsFocus = false

        var preferredLocale: Locale? {
            self.language?.locale
        }

        override init(frame: CGRect, textContainer: NSTextContainer?) {
            _ = Self.installAdditionalLocales
            super.init(frame: frame, textContainer: textContainer)
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override var textInputMode: UITextInputMode? {
            guard let language = self.language else {
                return super.textInputMode
            }

            if let suggested = KeyboardInputMode.suggestedMode(for: language.locale) {
                return suggested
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
            if changed, self.isFirstResponder {
                self.reloadInputViews()
            }
            guard focused, self.window != nil, !self.isFirstResponder else {
                return
            }

            self.becomeFirstResponder()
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

/// Resolves a keyboard input mode for any locale even when that keyboard isn't enabled in Settings,
/// falling back gracefully if UIKit changes these private selectors.
enum KeyboardInputMode {
    private static let controllerClassName = #Obfuscate("UIKeyboardInputModeController")
    private static let sharedSelectorName = #Obfuscate("sharedInputModeController")
    private static let suggestedSelectorName = #Obfuscate("suggestedInputModesForLocales:")
    private static let additionalLocalesSelectorName = #Obfuscate("_additionalTextInputLocales")
    private static let getterEncoding = #Obfuscate("@@:")

    static func installAdditionalLocalesOverride(on responderClass: AnyClass) {
        let selector = NSSelectorFromString(Self.additionalLocalesSelectorName)
        guard UIResponder.instancesRespond(to: selector) else {
            return
        }
        let block: @convention(block) (AnyObject) -> NSArray = { object in
            guard let textView = object as? LanguageEditor.TextView, let locale = textView.preferredLocale else {
                return []
            }
            return [locale as NSLocale]
        }
        let imp = imp_implementationWithBlock(block)
        _ = class_addMethod(responderClass, selector, imp, Self.getterEncoding)
    }

    static func suggestedMode(for locale: Locale) -> UITextInputMode? {
        guard let controllerClass = NSClassFromString(Self.controllerClassName) as? NSObject.Type else {
            return nil
        }
        let sharedSelector = NSSelectorFromString(Self.sharedSelectorName)
        guard controllerClass.responds(to: sharedSelector),
              let controller = controllerClass.perform(sharedSelector)?.takeUnretainedValue() as? NSObject else {
            return nil
        }
        let suggestedSelector = NSSelectorFromString(Self.suggestedSelectorName)
        guard controller.responds(to: suggestedSelector),
              let modes = controller.perform(suggestedSelector, with: [locale as NSLocale])?
                  .takeUnretainedValue() as? [UITextInputMode] else {
            return nil
        }
        return modes.first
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
