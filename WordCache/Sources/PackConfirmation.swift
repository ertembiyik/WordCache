#if os(macOS)
import AppKit
import ComponentKit
import MCPServerKit
import WordsKit

enum PackConfirmation {
    static func request(_ action: PackAction) async -> Bool {
        guard NSApp.isActive,
              let window = NSApp.keyWindow,
              window.isVisible,
              window.attachedSheet == nil,
              !Task.isCancelled else {
            return false
        }
        let alert = NSAlert()
        let confirm: String
        switch action {
        case .delete(let title, let count):
            alert.messageText = count == 0 ? WordCacheStrings.PackAction.delete(title) : WordCacheStrings.PackAction.all(title)
            if count > 0 {
                alert.informativeText = ComponentKitStrings.Pack.words(count)
            }
            confirm = WordsKitStrings.Packs.delete

        case .remove(let title, let count):
            alert.messageText = WordCacheStrings.PackAction.remove(title)
            alert.informativeText = ComponentKitStrings.Pack.words(count)
            confirm = ComponentKitStrings.Common.ok

        case .share(let title):
            alert.messageText = WordCacheStrings.PackAction.share(title)
            confirm = WordsKitStrings.Packs.link
        }
        alert.addButton(withTitle: WordsKitStrings.Packs.cancel)
        alert.addButton(withTitle: confirm)
        let timeout = Task {
            do { try await Task.sleep(for: .seconds(60)) } catch { return }
            if window.attachedSheet === alert.window {
                window.endSheet(alert.window, returnCode: .cancel)
            }
        }
        defer { timeout.cancel() }
        let result = await alert.beginSheetModal(for: window)
        return result == .alertSecondButtonReturn && NSApp.isActive && !Task.isCancelled
    }
}
#endif
