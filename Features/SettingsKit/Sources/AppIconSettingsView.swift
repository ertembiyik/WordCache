import ComponentKit
import SwiftUI

/// Pick the app's icon; the system confirms the change with its own alert.
struct AppIconSettingsView: View {

    @Binding var current: AppIcon

    @State private var error: any Error?

    var body: some View {
        List {
            Section {
                ForEach(AppIcon.allCases) { icon in
                    Button {
                        self.select(icon)
                    } label: {
                        HStack(spacing: 16) {
                            icon.preview
                                .resizable()
                                .frame(width: 60, height: 60)
                                .clipShape(.rect(cornerRadius: 60 * 0.2237))
                                .accessibilityHidden(true)

                            Text(icon.title)
                                .foregroundStyle(.primary)

                            Spacer(minLength: 12)

                            if icon == self.current {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(.rect)
                    }
                    .accessibilityAddTraits(icon == self.current ? .isSelected : [])
                }
            }
            .tint(.primary)
        }
        .softEdges()
        .navigationTitle(SettingsKitStrings.Settings.appIcon)
        .navigationBarTitleDisplayMode(.inline)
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
