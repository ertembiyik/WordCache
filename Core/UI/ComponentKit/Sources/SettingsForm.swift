public import SwiftUI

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
        .labelStyle(.titleAndIcon)
        #endif
    }

}
