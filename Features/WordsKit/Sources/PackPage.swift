import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import SwiftUI
import WordModelKit

struct PackPage: View {
    let id: UUID
    let study: () -> Void
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders
    @Injected(\Container.packClient) private var client
    @Environment(\.dismiss) private var dismiss
    @State private var hidden = Set<UUID>()
    @Fetch private var response = PackRequest.Value()
    @State private var stage: Stage?
    @State private var sheet: Sheet?
    @State private var deleting = false
    @State private var revoking = false
    @State private var error: any Error?
    @State private var action: Action?

    enum Action: Equatable {
        case edit
        case share
        case delete(Bool)
        case revoke
    }

    enum Sheet: Identifiable {
        case editor(PackSnapshot)
        case sharing(PackSnapshot)
        var id: UUID {
            switch self {
            case .editor(let snapshot), .sharing(let snapshot): snapshot.pack.id
            }
        }
    }

    var body: some View {
        let request = PackRequest(id: self.id, stage: self.stage)
        Group {
            if let pack = self.response.pack {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        PackByline(author: pack.author, learn: pack.learn, speak: pack.speak).padding(.bottom, 18)
                        StagePicker(counts: self.response.counts, selection: self.$stage).padding(.bottom, 10)
                        if !pack.times.isEmpty {
                            PackReminderRow(minutes: pack.minutes, enabled: pack.remindersEnabled) { enabled in
                                try await self.vocabulary.setPackReminders(enabled, pack: pack)
                                await self.reminders.reschedule()
                            }
                            DashedDivider()
                        } else if pack.origin == .own {
                            Button(WordsKitStrings.Packs.suggest, systemImage: "clock") { self.action = .edit }
                                .buttonStyle(.borderless).padding(.vertical, 14)
                            DashedDivider()
                        }
                        ForEach(self.response.words) { word in
                            WordRow(word: word, isTranslationHidden: self.hidden.contains(word.id)) {
                                if self.hidden.remove(word.id) == nil {
                                    self.hidden.insert(word.id)
                                }
                            }
                            DashedDivider()
                        }
                    }.padding(.horizontal, 20).readableWidth()
                }.navigationTitle(pack.title)
                    .toolbar {
                        ToolbarItem(placement: .barTrailing) {
                            Button(WordsKitStrings.Packs.share, systemImage: "square.and.arrow.up") { self.action = .share }
                        }
                        ToolbarItem(placement: .barTrailing) {
                            Menu {
                                if pack.origin == .own {
                                    Button(WordsKitStrings.Packs.edit) { self.action = .edit }
                                }
                                if pack.deleteToken != nil {
                                    Button(WordsKitStrings.Packs.revoke, role: .destructive) { self.revoking = true }
                                } else {
                                    Button(WordsKitStrings.Packs.delete, role: .destructive) { self.deleting = true }
                                }
                            } label: { Image(systemName: "ellipsis.circle") }
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        Button(ComponentKitStrings.Pack.study(self.response.due), action: self.study)
                            .buttonStyle(.primary).disabled(self.response.due == 0).padding().readableWidth()
                    }
                    .confirmationDialog(WordsKitStrings.Packs.delete, isPresented: self.$deleting, titleVisibility: .visible) {
                        Button(WordsKitStrings.Packs.keep) { self.action = .delete(false) }
                        Button(WordsKitStrings.Packs.deleteWords, role: .destructive) { self.action = .delete(true) }
                    }
                    .confirmationDialog(WordsKitStrings.Packs.revoke, isPresented: self.$revoking, titleVisibility: .visible) {
                        Button(WordsKitStrings.Packs.revoke, role: .destructive) { self.action = .revoke }
                    }
            } else {
                ProgressView()
            }
        }
        .task(id: request) {
            do { try await self.$response.load(request) }
            catch is CancellationError { return }
            catch { self.error = error }
        }
        .sheet(item: self.$sheet) { item in
            switch item {
            case .editor(let snapshot):
                PackEditor(learn: snapshot.pack.learn, speak: snapshot.pack.speak, original: snapshot) { _ in }
            case .sharing(let snapshot): PackShareView(snapshot: snapshot)
            }
        }
        .task(id: self.action) {
            guard let action = self.action else {
                return
            }
            defer { self.action = nil }
            do {
                let snapshot = try await self.vocabulary.snapshot(self.id)
                try Task.checkCancellation()
                switch action {
                case .edit: self.sheet = .editor(snapshot)

                case .share: self.sheet = .sharing(snapshot)

                case .delete(let words):
                    try await self.vocabulary.deletePack(snapshot, deleteWords: words)
                    await self.reminders.reschedule()
                    self.dismiss()

                case .revoke: try await self.vocabulary.revoke(snapshot.pack, using: self.client)
                }
            } catch { self.error = error }
        }.errorAlert(self.$error)
    }
}
