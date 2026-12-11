import ComponentKit
import FactoryKit
import LearningKit
import SQLiteData
import SwiftUI
import WordModelKit

/// Light or dark, and which icon the app wears; the system confirms an icon change with its own alert. A Mac app's
/// icon can't be changed by the person, so there the page is the colour scheme alone.
struct AppearanceSettingsView: View {

    #if os(iOS)
    @Binding var appIcon: AppIcon
    #endif

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @State private var error: any Error?

    @Injected(\Container.vocabulary) private var vocabulary

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 16) {
                    self.header(
                        SettingsKitStrings.Appearance.colorScheme,
                        detail: SettingsKitStrings.Appearance.ColorScheme.detail,
                    )

                    HStack(spacing: 10) {
                        ForEach(Appearance.allCases, id: \.self) { appearance in
                            self.tile(appearance)
                        }
                    }
                }

                #if os(iOS)
                if UIApplication.shared.supportsAlternateIcons {
                    VStack(alignment: .leading, spacing: 8) {
                        self.header(SettingsKitStrings.Appearance.appIcon, detail: nil)

                        VStack(spacing: 0) {
                            ForEach(AppIcon.allCases) { icon in
                                self.row(icon)
                            }
                        }
                    }
                }
                #endif
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .readableContentMargins()
        .softEdges()
        .navigationTitle(SettingsKitStrings.Appearance.title)
        .inlineNavigationTitle()
        #if os(iOS)
        .animation(.snappy(duration: 0.2), value: self.appIcon)
        #endif
        .animation(.snappy(duration: 0.2), value: self.settings?.appearance)
        .errorAlert(self.$error)
    }

    private func header(_ title: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(.title2, design: .rounded, weight: .bold))
            if let detail {
                Text(detail)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func tile(_ appearance: Appearance) -> some View {
        let isSelected = (self.settings?.appearance ?? .system) == appearance
        return Button {
            guard !isSelected else {
                return
            }

            do {
                try self.vocabulary.updateSettings { $0.appearance = appearance }
                Haptics.selection()
            } catch {
                self.error = error
            }
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: Self.symbol(of: appearance))
                    .font(.system(size: 26, weight: .medium))
                Text(Self.title(of: appearance))
                    .font(.system(.headline, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .foregroundStyle(isSelected ? .primary : .tertiary)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(Color.primary, lineWidth: 2.5)
                    .opacity(isSelected ? 1 : 0)
            }
            .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    #if os(iOS)
    private func row(_ icon: AppIcon) -> some View {
        Button {
            self.select(icon)
        } label: {
            HStack(spacing: 14) {
                icon.preview
                    .resizable()
                    .frame(width: 60, height: 60)
                    .clipShape(.rect(cornerRadius: 60 * 0.2237))
                    .overlay {
                        RoundedRectangle(cornerRadius: 60 * 0.2237)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(icon.title)
                        .font(.system(.headline, design: .rounded))
                    Text(icon.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .opacity(icon == self.appIcon ? 1 : 0)
            }
            .padding(.vertical, 10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(icon == self.appIcon ? .isSelected : [])
    }

    private func select(_ icon: AppIcon) {
        guard icon != self.appIcon else {
            return
        }

        Task {
            do {
                try await UIApplication.shared.setAlternateIconName(icon.alternateIconName)
                self.appIcon = icon
                Haptics.selection()
            } catch {
                self.error = error
            }
        }
    }
    #endif

    private static func symbol(of appearance: Appearance) -> String {
        switch appearance {
        case .system:
            "circle.lefthalf.filled"
        case .light:
            "sun.max"
        case .dark:
            "moon.fill"
        }
    }

    private static func title(of appearance: Appearance) -> String {
        switch appearance {
        case .system:
            SettingsKitStrings.Appearance.system
        case .light:
            SettingsKitStrings.Appearance.light
        case .dark:
            SettingsKitStrings.Appearance.dark
        }
    }

}
