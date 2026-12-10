public import SwiftUI

/// The container of settings rows: iOS's grouped list, and on a Mac the grouped form a settings window uses, with
/// titles only, as a Mac's settings have no icon tiles.
public struct SettingsForm<Content: View>: View {

    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        #if os(iOS)
        List {
            self.content
        }
        #else
        Form {
            self.content
        }
        .formStyle(.grouped)
        .labelStyle(.titleOnly)
        #endif
    }

}
