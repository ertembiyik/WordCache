import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
import SwiftUI
import WordModelKit

struct PackPage: View {
    let id: UUID
    let suggestion: PackSuggestion
    let study: () -> Void
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders
    @Injected(\Container.packClient) private var client
    @Environment(\.dismiss) private var dismiss
    @State private var hidden = Set<UUID>()
    @Fetch private var response = PackRequest.Value()
    @State private var sheet: Sheet?
    @State private var deleting = false
    @State private var revoking = false
    @State private var error: any Error?
    @State private var shareFailure: String?
    @State private var action: Action?
    @State private var upload: Task<URL, any Error>?

    enum Action: Equatable {
        case edit
        case share
        case delete(Bool)
        case revoke
    }

    enum Sheet: Identifiable {
        case editor(PackSnapshot)
        case sharing(URL)
        var id: String {
            switch self {
            case .editor(let snapshot): snapshot.pack.id.uuidString
            case .sharing(let url): url.absoluteString
            }
        }
    }

    var body: some View {
        let request = PackRequest(id: self.id)
        Group {
            if let pack = self.response.pack {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        VStack(spacing: 8) {
                            PackCover(starterKey: pack.starterKey, title: pack.title, color: pack.color, icon: pack.icon)
                                .frame(maxWidth: 124)
                            Text(pack.title)
                                .font(.system(.title, design: .rounded, weight: .bold))
                                .multilineTextAlignment(.center)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, 4)
                            PackByline(author: pack.author, learn: pack.learn, speak: pack.speak)
                            let words = StarterPack.Level.description(key: pack.starterKey, count: self.response.words.count)
                            let mastered = ComponentKitStrings.Pack.mastered(self.response.mastered)
                            Text(verbatim: "\(words) · \(mastered)").font(.subheadline).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity).padding(.bottom, 16)
                        if self.response.due == 0 {
                            self.suggestion
                        }
                        if !pack.times.isEmpty {
                            PackReminderRow(minutes: pack.minutes, enabled: pack.remindersEnabled) { enabled in
                                try await self.vocabulary.setPackReminders(enabled, pack: pack)
                                await self.reminders.reschedule()
                            }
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
                }.disabled(self.action != nil)
                    .toolbar {
                        ToolbarItem(placement: .barTrailing) {
                            if self.action == .share {
                                ProgressView()
                            } else {
                                self.shareButton(pack)
                            }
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
                    .softEdges().safeAreaBar(edge: .bottom) {
                        Button(action: self.study) {
                            Text(ComponentKitStrings.Pack.study(self.response.due))
                                .font(.system(.body, design: .rounded, weight: .semibold))
                                .foregroundStyle(Color.systemBackground)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(self.response.due == 0 ? Color.gray : Color.primary, in: .capsule)
                                .contentShape(.capsule)
                        }
                        .buttonStyle(.plain)
                        .disabled(self.response.due == 0)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .readableWidth()
                    }
                    .confirmationDialog(WordsKitStrings.Packs.delete, isPresented: self.$deleting, titleVisibility: .visible) {
                        PackRemovalActions { self.action = .delete($0) }
                    }
                    .confirmationDialog(WordsKitStrings.Packs.revoke, isPresented: self.$revoking, titleVisibility: .visible) {
                        Button(WordsKitStrings.Packs.revoke, role: .destructive) { self.action = .revoke }
                    }
            } else {
                ProgressView()
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #else
        .navigationTitle(self.response.pack?.title ?? "")
        #endif
        .task(id: request) {
            do { try await self.$response.load(request) }
            catch is CancellationError { return }
            catch { self.error = error }
        }
        .sheet(item: self.$sheet) { item in
            switch item {
            case .editor(let snapshot):
                PackEditor(learn: snapshot.pack.learn, speak: snapshot.pack.speak, original: snapshot) { _ in }
            case .sharing(let url): PublishedPackLink(url: url)
            }
        }
        .task(id: self.action) {
            guard let action = self.action else {
                return
            }
            defer { self.action = nil }
            do {
                // An upload goes on after its action is replaced, and changes the pack when it ends.
                if action == .edit || action == .share {
                    _ = try? await self.upload?.value
                    try Task.checkCancellation()
                }
                let snapshot = try await self.vocabulary.snapshot(self.id)
                try Task.checkCancellation()
                switch action {
                case .edit: self.sheet = .editor(snapshot)

                case .share:
                    let upload = Task { try await self.vocabulary.share(snapshot, using: self.client) }
                    self.upload = upload
                    let url = try await upload.value
                    try Task.checkCancellation()
                    self.sheet = .sharing(url)

                case .delete(let words):
                    try await self.vocabulary.deletePack(snapshot, deleteWords: words)
                    await self.reminders.reschedule()
                    self.dismiss()

                case .revoke: try await self.vocabulary.revoke(snapshot.pack, using: self.client)
                }
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                if action == .share {
                    switch error {
                    case PackClient.UploadFailure.rejected(429): self.shareFailure = WordsKitStrings.Packs.rateLimit
                    case let error as URLError where error.code == .notConnectedToInternet:
                        self.shareFailure = error.localizedDescription
                    default: self.shareFailure = WordsKitStrings.Packs.fileFallback
                    }
                } else {
                    self.error = error
                }
            }
        }.errorAlert(self.$error)
    }

    private func shareButton(_ pack: WordPack) -> some View {
        PackShareView(pack: pack) { self.action = .share }
            .popover(isPresented: Binding(
                get: { self.shareFailure != nil },
                set: {
                    if !$0 {
                        self.shareFailure = nil
                    }
                },
            )) {
                VStack(spacing: 16) {
                    Text(WordsKitStrings.Packs.linkFailed).font(.headline)
                    Text(self.shareFailure ?? "").foregroundStyle(.secondary)
                    Button(ComponentKitStrings.Common.retry) {
                        self.shareFailure = nil
                        self.action = .share
                    }.buttonStyle(.borderedProminent)
                    ShareLink(
                        item: PackFile(pack: pack, vocabulary: self.vocabulary),
                        preview: SharePreview(pack.title),
                    ) {
                        Label(WordsKitStrings.Packs.file, systemImage: "doc")
                    }
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .frame(maxWidth: 360)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
    }
}
