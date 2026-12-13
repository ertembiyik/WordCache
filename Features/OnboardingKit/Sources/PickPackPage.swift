import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct PickPackPage: View {
    let packs: [StarterPack]
    let canPickWord: Bool
    let onWord: () -> Void
    let onPick: (StarterPack) async -> Void

    @State private var selection: StarterPack?
    @State private var saving = false

    var body: some View {
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Packs.title,
            subtitle: OnboardingKitStrings.Onboarding.Packs.subtitle,
        ) {
            ScrollView {
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 12) {
                    ForEach(self.packs) { pack in
                        Button {
                            self.selection = pack
                            Haptics.selection()
                        } label: {
                            PackTile(
                                tint: PackTile.tint(for: pack.id),
                                title: pack.document.title,
                                word: pack.document.cards.first?.word,
                                count: pack.document.cards.count,
                                selected: (self.selection ?? self.packs.first) == pack,
                            )
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal, 20).padding(.vertical, 12)
            }.scrollBounceBehavior(.basedOnSize)
        } footer: {
            VStack {
                if self.canPickWord {
                    Button(OnboardingKitStrings.Onboarding.Packs.single, action: self.onWord)
                        .buttonStyle(.plain).foregroundStyle(.secondary).frame(minHeight: 44)
                }
                Button(OnboardingKitStrings.Onboarding.continue) {
                    guard let pack = self.selection ?? self.packs.first else {
                        return
                    }
                    self.saving = true
                    Task {
                        await self.onPick(pack)
                        self.saving = false
                    }
                }.buttonStyle(.primary)
            }
        }.disabled(self.saving)
    }
}
