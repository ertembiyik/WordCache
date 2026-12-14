import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
public import SwiftUI
public import WordModelKit

public struct PackImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders
    @State private var enabled = false
    @State private var saving = false
    @State private var error: any Error?

    private let document: WordPackDocument
    private let starterKey: String?
    private let shareID: String?
    private let added: (UUID) -> Void

    public init(document: WordPackDocument, starterKey: String? = nil, shareID: String? = nil, added: @escaping (UUID) -> Void) {
        self.document = document
        self.starterKey = starterKey
        self.shareID = shareID
        self.added = added
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    PackCover(
                        starterKey: self.starterKey,
                        title: self.document.title,
                        color: self.document.color,
                        icon: self.document.icon,
                    ).frame(maxWidth: 154).padding(.bottom, 14)
                    Text(self.document.title).font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)
                    PackByline(author: self.document.author, learn: self.document.learn, speak: self.document.speak).padding(
                        .top,
                        6,
                    )
                    Text(StarterPack.Level.description(key: self.starterKey, count: self.document.cards.count))
                        .foregroundStyle(.secondary).padding(
                            .bottom,
                            18,
                        )
                    let minutes = WordPack.minutes(for: self.document.reminders ?? [])
                    if !minutes.isEmpty {
                        PackReminderRow(minutes: minutes, enabled: self.enabled) { self.enabled = $0 }
                        DashedDivider()
                    }
                    ForEach(Array(self.document.cards.enumerated()), id: \.offset) { _, card in
                        LabeledContent(card.word, value: card.translation).padding(.vertical, 14)
                        DashedDivider()
                    }
                }.padding(.horizontal, 20).readableWidth()
            }
            .softEdges().safeAreaBar(edge: .bottom) {
                Button(WordsKitStrings.Packs.add) { self.saving = true }
                    .buttonStyle(.primary).padding(.horizontal, 20).padding(.vertical, 12).readableWidth()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(WordsKitStrings.Packs.cancel, systemImage: "xmark") { self.dismiss() }.labelStyle(.iconOnly)
                }
            }
            .disabled(self.saving)
            .task(id: self.saving) {
                guard self.saving else {
                    return
                }
                do {
                    let result = try await self.vocabulary.importPack(
                        self.document,
                        origin: self.starterKey == nil
                            ? .shared
                            : .starter,
                        starterKey: self.starterKey,
                        shareID: self.shareID,
                        remindersEnabled: self.enabled,
                    )
                    if self.enabled {
                        await self.reminders.reschedule()
                    }
                    self.dismiss()
                    self.added(result.pack.id)
                } catch {
                    self.error = error
                    self.saving = false
                }
            }.errorAlert(self.$error)
        }.packSheet()
    }

}

extension View {
    func packSheet() -> some View {
        #if os(macOS)
        self.frame(minWidth: 480, minHeight: 540)
        #else
        self
        #endif
    }
}
