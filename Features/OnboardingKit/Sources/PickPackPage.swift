import ComponentKit
import LearningKit
import SwiftUI
import WordModelKit

struct PickPackPage: View {
    let packs: [StarterPack]
    let canPickWord: Bool
    let onWord: () -> Void
    let onPick: ([StarterPack]) -> Void

    @State private var level: StarterPack.Level?
    @State private var selection = [String]()

    private var levels: [StarterPack.Level] {
        StarterPack.Level.allCases.filter { level in self.packs.contains { $0.level == level } }
    }

    private var currentLevel: StarterPack.Level {
        self.level ?? self.levels.first ?? .starter
    }

    var body: some View {
        let level = self.currentLevel
        OnboardingPage(
            title: OnboardingKitStrings.Onboarding.Packs.title,
            subtitle: OnboardingKitStrings.Onboarding.Packs.subtitle,
        ) {
            VStack(spacing: 0) {
                if self.levels.count > 1 {
                    self.levelPicker
                }
                ScrollView {
                    LazyVGrid(columns: [.init(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                        ForEach(self.packs.filter { $0.level == level }) { pack in
                            self.choice(pack)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                }
                .scrollBounceBehavior(.basedOnSize)
                .id(level)
            }
        } footer: {
            VStack {
                if self.canPickWord {
                    Button(OnboardingKitStrings.Onboarding.Packs.single, action: self.onWord)
                        .buttonStyle(.plain).foregroundStyle(.secondary).frame(minHeight: 44)
                }
                Button(self.selection.isEmpty
                    ? OnboardingKitStrings.Onboarding.continue
                    : OnboardingKitStrings.Onboarding.Packs.add(self.selection.count)) {
                        self.onPick(self.selection.compactMap { id in self.packs.first { $0.id == id } })
                    }
                    .buttonStyle(.primary)
                    .disabled(self.selection.isEmpty)
            }
        }
    }

    private var levelPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(self.levels, id: \.self) { level in
                    PackFilterChip(level.label, selected: self.currentLevel == level) {
                        self.level = level
                    }
                }
            }
        }
        .contentMargins(.horizontal, 24)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .padding(.top, 12)
    }

    private func choice(_ pack: StarterPack) -> some View {
        Button {
            if let index = self.selection.firstIndex(of: pack.id) {
                self.selection.remove(at: index)
            } else {
                self.selection.append(pack.id)
            }
            Haptics.selection()
        } label: {
            PackTile(
                starterKey: pack.id,
                title: pack.document.title,
                count: pack.document.cards.count,
                icon: pack.document.icon,
                selected: self.selection.contains(pack.id),
            )
        }.buttonStyle(.plain)
    }
}

extension StarterPack.Level {
    fileprivate var label: String {
        switch self {
        case .starter: OnboardingKitStrings.Onboarding.Packs.beginner
        case .intermediate: OnboardingKitStrings.Onboarding.Packs.intermediate
        case .advanced: OnboardingKitStrings.Onboarding.Packs.advanced
        }
    }
}
