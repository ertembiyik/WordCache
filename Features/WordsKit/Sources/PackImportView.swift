import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
public import SwiftUI
public import WordModelKit

public struct PackImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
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
                    self.fan
                    Text(self.document.title).font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)
                    PackByline(author: self.document.author, learn: self.document.learn, speak: self.document.speak).padding(
                        .top,
                        6,
                    )
                    Text(ComponentKitStrings.Pack.words(self.document.cards.count)).foregroundStyle(.secondary).padding(
                        .bottom,
                        18,
                    )
                    let minutes = WordPack(document: self.document, origin: .shared).minutes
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
            .safeAreaInset(edge: .bottom) {
                Button(WordsKitStrings.Packs.add) { self.saving = true }
                    .buttonStyle(.primary).padding().readableWidth()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(WordsKitStrings.Packs.cancel) { self.dismiss() } }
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

    private var fan: some View {
        ZStack {
            ForEach(Array(self.document.cards.prefix(3).enumerated()), id: \.offset) { index, card in
                let side = [0, -1, 1][index]
                let tint: CardTint = [.sky, .peach, .mint][index]
                Text(card.word).font(.caption.bold()).lineLimit(2).minimumScaleFactor(0.65)
                    .padding(6).frame(width: 90, height: 118)
                    .background(tint.fill(for: self.scheme), in: .rect(cornerRadius: 18))
                    .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.4), lineWidth: 3) }
                    .rotationEffect(.degrees(Double(side * 10))).offset(x: CGFloat(side * 68), y: side == 0 ? 0 : 12)
                    .zIndex(side == 0 ? 1 : 0)
            }
        }.padding(.bottom, 36).accessibilityHidden(true)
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
