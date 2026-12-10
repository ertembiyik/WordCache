import ComponentKit
import FactoryKit
import OSLog
import SwiftUI
import TipJarKit

/// Leave a tip: what a tip is, the tips to choose from, and one button that buys the chosen one.
struct SupportSheet: View {

    let tips: [Tip]

    let onTipped: () -> Void

    @State private var selected: Tip

    @State private var isBuying = false

    @State private var isShowingFailure = false

    @State private var isShowingPending = false

    @Environment(\.dismiss) private var dismiss

    @Injected(\Container.tipJarManager) private var tipJar

    /// Opens on the middle tip.
    init(tips: [Tip], onTipped: @escaping () -> Void) {
        self.tips = tips
        self.onTipped = onTipped
        self._selected = State(initialValue: tips[tips.count / 2])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Text(SettingsKitStrings.Support.message)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: 0) {
                        ForEach(self.tips) { tip in
                            if tip != self.tips.first {
                                Divider()
                                    .padding(.leading, 16)
                            }
                            self.row(tip)
                        }
                    }
                    .background(Color.tertiarySystemFill, in: .rect(cornerRadius: 24))
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button {
                    self.buy()
                } label: {
                    if self.isBuying {
                        ProgressView()
                            .tint(Color.systemBackground)
                    } else {
                        Text(SettingsKitStrings.Support.confirm(self.selected.price))
                    }
                }
                .buttonStyle(.primary)
                .disabled(self.isBuying)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 16)
            }
            .navigationTitle(SettingsKitStrings.Support.sheetTitle)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .sheetClose) {
                    Button(role: .close) {
                        self.dismiss()
                    }
                }
            }
            .alert(SettingsKitStrings.Support.failed, isPresented: self.$isShowingFailure) {
                Button(SettingsKitStrings.Common.ok, role: .cancel) { }
            }
            .alert(SettingsKitStrings.Support.Pending.title, isPresented: self.$isShowingPending) {
                Button(SettingsKitStrings.Common.ok, role: .cancel) {
                    self.dismiss()
                }
            } message: {
                Text(SettingsKitStrings.Support.Pending.message)
            }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(width: 420, height: 440)
        #endif
        .interactiveDismissDisabled(self.isBuying)
    }

    private func row(_ tip: Tip) -> some View {
        Button {
            guard tip != self.selected else {
                return
            }

            Haptics.selection()
            self.selected = tip
        } label: {
            HStack(spacing: 12) {
                Image(systemName: tip == self.selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(tip == self.selected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.tertiary))
                    .contentTransition(.symbolEffect(.replace))

                Text(tip.title)
                    .font(.system(.body, design: .rounded, weight: .medium))

                Spacer(minLength: 12)

                Text(tip.price)
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(self.isBuying)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SettingsKitStrings.Support.Tip.a11y(tip.title, tip.price))
        .accessibilityAddTraits(tip == self.selected ? [.isButton, .isSelected] : .isButton)
    }

    private func buy() {
        self.isBuying = true
        Task {
            defer {
                self.isBuying = false
            }
            do {
                switch try await self.tipJar.buy(self.selected.id) {
                case .paid:
                    Haptics.success()
                    self.onTipped()
                    self.dismiss()

                case .cancelled:
                    break

                case .pending:
                    self.isShowingPending = true
                }
            } catch {
                Logger.settings.notice("A tip failed: \(error, privacy: .public)")
                self.isShowingFailure = true
            }
        }
    }

}
