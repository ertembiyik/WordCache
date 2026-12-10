import ComponentKit
import SwiftUI

/// Pick the app's icon from a grid; the system confirms the change with its own alert.
struct AppIconSettingsView: View {

    @Binding var current: AppIcon

    @State private var error: any Error?

    private static let columns = [GridItem(.adaptive(minimum: 76), spacing: 20)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Self.columns, spacing: 20) {
                ForEach(Array(AppIcon.all.enumerated()), id: \.element) { index, icon in
                    Button {
                        self.select(icon)
                    } label: {
                        icon.preview
                            .resizable()
                            .aspectRatio(1, contentMode: .fit)
                            .clipShape(.rect(cornerRadius: 18))
                            .padding(5)
                            .overlay {
                                RoundedRectangle(cornerRadius: 23)
                                    .strokeBorder(Color.accentColor, lineWidth: 3)
                                    .opacity(icon == self.current ? 1 : 0)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(SettingsKitStrings.AppIcon.numbered(index + 1))
                    .accessibilityAddTraits(icon == self.current ? .isSelected : [])
                }
            }
            .padding(20)
        }
        .readableContentMargins()
        .softEdges()
        .navigationTitle(SettingsKitStrings.Settings.appIcon)
        .navigationBarTitleDisplayMode(.inline)
        .animation(.snappy(duration: 0.2), value: self.current)
        .errorAlert(self.$error)
    }

    private func select(_ icon: AppIcon) {
        guard icon != self.current else {
            return
        }

        Task {
            do {
                try await UIApplication.shared.setAlternateIconName(icon.alternateIconName)
                self.current = icon
                Haptics.selection()
            } catch {
                self.error = error
            }
        }
    }

}
