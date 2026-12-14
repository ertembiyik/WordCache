import ComponentKit
import SwiftUI
import WordModelKit

struct PracticeMenu: ToolbarContent {
    let packs: [WordPack]
    @Binding var selection: Set<UUID>

    private var title: String {
        if self.selection.count == 1, let pack = self.packs.first(where: { self.selection.contains($0.id) }) {
            return pack.title
        }
        return self.selection.isEmpty
            ? LearnKitStrings.Learn.allWords
            : LearnKitStrings.Learn.packs(self.selection.count.formatted())
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: .barLeading) {
            Menu {
                Button {
                    self.selection.removeAll()
                } label: {
                    if self.selection.isEmpty {
                        Label(LearnKitStrings.Learn.allWords, systemImage: "checkmark")
                    } else {
                        Text(LearnKitStrings.Learn.allWords)
                    }
                }
                Divider()
                ForEach(self.packs) { pack in
                    Toggle(isOn: Binding {
                        self.selection.contains(pack.id)
                    } set: { selected in
                        if selected {
                            self.selection.insert(pack.id)
                        } else {
                            self.selection.remove(pack.id)
                        }
                    }) {
                        PackMenuLabel(pack: pack)
                    }
                    #if os(iOS)
                    .menuActionDismissBehavior(.disabled)
                    #endif
                }
            } label: {
                #if os(iOS)
                HStack(spacing: 6) {
                    Text(self.title).font(.title.bold()).lineLimit(1).minimumScaleFactor(0.65)
                    if !self.packs.isEmpty {
                        Image(systemName: "chevron.down").font(.subheadline.bold()).foregroundStyle(.secondary)
                    }
                }
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                #else
                Text(self.title)
                #endif
            }
            .disabled(self.packs.isEmpty)
        }
        #if os(iOS)
        .sharedBackgroundVisibility(.hidden)
        #endif
    }
}
