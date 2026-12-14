import ComponentKit
import FactoryKit
import LearningKit
import RemindersKit
import SQLiteData
public import SwiftUI
import WordModelKit

public enum PackDestination: Hashable {
    case pack(UUID)
    case study(UUID)
}

public struct PacksView<Study: View>: View {
    @Fetch(PacksRequest()) private var packs = [PacksRequest.Row]()
    @FetchOne(AppSettings.find()) private var settings: AppSettings?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding private var path: [PackDestination]
    @State private var query = ""
    @State private var expanded = false
    @State private var topic: PackTopic?
    @State private var sheet: Sheet?
    @Injected(\Container.vocabulary) private var vocabulary
    @Injected(\Container.reminders) private var reminders
    @State private var removal: PackSnapshot?
    @State private var action: Action?
    @State private var error: any Error?
    private let title: String
    private let study: (UUID, PackSuggestion) -> Study

    private enum Action: Equatable {
        case add(StarterPack)
        case edit(UUID)
        case delete(PackSnapshot, Bool)
        case confirm(UUID)
    }

    private enum Sheet: Identifiable {
        case starter(StarterPack)
        case create
        case editor(PackSnapshot)
        var id: String {
            switch self {
            case .starter(let pack): pack.id
            case .create: "create"
            case .editor(let snapshot): snapshot.pack.id.uuidString
            }
        }
    }

    public init(title: String, path: Binding<[PackDestination]>, @ViewBuilder study: @escaping (UUID, PackSuggestion) -> Study) {
        self.title = title
        self._path = path
        self.study = study
    }

    private func suggestion(_ id: UUID) -> PackSuggestion {
        PackSuggestion(id: id, preview: { self.sheet = .starter($0) }, add: { self.action = .add($0) })
    }

    public var body: some View {
        NavigationStack(path: self.$path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    if let settings = self.settings {
                        let discovery = PackDiscovery(
                            learn: settings.selectedLanguage,
                            speak: settings.translationLanguage,
                            rows: self.packs,
                        )
                        let search = self.query.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !search.isEmpty {
                            PackSearch(query: search, discovery: discovery, saved: self.packs) { rows, matches in
                                self.library(rows)
                                if !matches.isEmpty {
                                    self.heading(WordsKitStrings.Packs.explore)
                                    self.topicRows(matches, query: search)
                                }
                            }
                        } else {
                            self.browse(discovery)
                        }
                    } else {
                        self.library(self.packs)
                    }
                }.padding(.vertical, 12).readableWidth()
            }
            .softEdges()
            .searchable(text: self.$query)
            .scrollDismissesKeyboard(.immediately)
            #if os(iOS)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .barLeading) {
                    Text(self.title).largeToolbarTitle().accessibilityAddTraits(.isHeader)
                }.sharedBackgroundVisibility(.hidden)
            }
            #else
            .navigationTitle(self.title)
            #endif
            .toolbar {
                ToolbarItem(placement: .barTrailing) { Button(
                    WordsKitStrings.Packs.create,
                    systemImage: "plus.rectangle.on.rectangle",
                ) { self.sheet = .create }.disabled(self.settings == nil) }
            }
            .navigationDestination(for: PackDestination.self) { destination in
                switch destination {
                case .pack(let id): PackPage(id: id, suggestion: self.suggestion(id)) { self.path.append(.study(id)) }
                case .study(let id):
                    self.study(id, self.suggestion(id))
                        .navigationTitle(self.packs.first { $0.pack.id == id }?.pack.title ?? "")
                        .inlineNavigationTitle()
                }
            }
            .sheet(item: self.$sheet) { sheet in
                switch sheet {
                case .starter(let starter):
                    PackImportView(document: starter.document, starterKey: starter.id) { self.path = [.pack($0)] }
                case .editor(let snapshot):
                    PackEditor(learn: snapshot.pack.learn, speak: snapshot.pack.speak, original: snapshot) { _ in }
                case .create:
                    if let settings = self.settings {
                        PackEditor(learn: settings.selectedLanguage.id, speak: settings.translationLanguage.id) {
                            self.path.append(.pack($0))
                        }
                    }
                }
            }
        }
        .disabled(self.action != nil)
        .task(id: self.action) {
            guard let action = self.action else {
                return
            }
            defer { self.action = nil }
            do {
                switch action {
                case .add(let pack):
                    try await self.vocabulary.importPack(pack.document, origin: .starter, starterKey: pack.id)
                case .edit(let id):
                    self.sheet = .editor(try await self.vocabulary.snapshot(id))
                case .confirm(let id):
                    self.removal = try await self.vocabulary.snapshot(id)
                case .delete(let snapshot, let words):
                    try await self.vocabulary.deletePack(snapshot, deleteWords: words)
                    await self.reminders.reschedule()
                }
            } catch { self.error = error }
        }
        .errorAlert(self.$error)
    }

    @ViewBuilder
    private func library(_ rows: [PacksRequest.Row]) -> some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                self.heading(WordsKitStrings.Packs.yours)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(rows, id: \.pack.id) { row in
                            Button { self.path.append(.pack(row.pack.id)) } label: {
                                PackTile(
                                    starterKey: row.pack.starterKey,
                                    title: row.pack.title,
                                    count: row.total,
                                    color: row.pack.color,
                                    icon: row.pack.icon,
                                    usesThumbnail: true,
                                    mastered: row.mastered,
                                )
                                .containerRelativeFrame(
                                    .horizontal,
                                    count: self.typeSize.isAccessibilitySize ? 2 : 3,
                                    spacing: 12,
                                )
                            }.buttonStyle(.plain)
                                .contextMenu {
                                    Button(WordsKitStrings.Packs.study, systemImage: "play.fill") {
                                        self.path = [.pack(row.pack.id), .study(row.pack.id)]
                                    }.disabled(row.total == 0)
                                    if row.pack.origin == .own {
                                        Button(WordsKitStrings.Packs.edit, systemImage: "pencil") {
                                            self.action = .edit(row.pack.id)
                                        }
                                    }
                                    if row.pack.deleteToken == nil {
                                        Button(WordsKitStrings.Packs.delete, systemImage: "trash", role: .destructive) {
                                            self.action = .confirm(row.pack.id)
                                        }
                                    }
                                }
                                .confirmationDialog(row.pack.title, isPresented: Binding(
                                    get: { self.removal?.pack.id == row.pack.id },
                                    set: {
                                        if !$0, self.removal?.pack.id == row.pack.id {
                                            self.removal = nil
                                        }
                                    },
                                ), titleVisibility: .visible, presenting: self.removal) { snapshot in
                                    PackRemovalActions { self.action = .delete(snapshot, $0) }
                                }
                        }
                    }.scrollTargetLayout()
                }.contentMargins(.horizontal, 12).scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
            }
        }
    }

    @ViewBuilder
    private func browse(_ discovery: PackDiscovery) -> some View {
        let catalog = discovery.featured + discovery.remaining
        if !catalog.isEmpty || self.packs.contains(where: { $0.pack.starterKey != nil }) {
            PackTopics(selection: self.$topic)
        }
        if let topic = self.topic {
            let matches = topic.packs(in: catalog)
            let saved = self.packs.filter { StarterPack.topic(for: $0.pack.starterKey ?? "") == topic }
            self.featured(matches.first, heading: topic.heading)
            self.library(saved)
            self.topicRows(Array(matches.dropFirst()))
            if matches.isEmpty, saved.isEmpty {
                ContentUnavailableView(topic.title, systemImage: topic.symbol)
            }
        } else {
            self.featured(catalog.first, heading: WordsKitStrings.Packs.forYou)
            self.library(self.packs)
            let remaining = Array(catalog.dropFirst())
            if !remaining.isEmpty {
                HStack {
                    self.heading(WordsKitStrings.Packs.explore)
                    Spacer()
                    if remaining.count > 3 {
                        Button(self.expanded ? WordsKitStrings.Packs.showLess : WordsKitStrings.Packs.seeAll) {
                            self.expanded.toggle()
                        }.buttonStyle(.borderless).padding(.trailing, 20)
                    }
                }
                self.topicRows(self.expanded ? remaining : Array(remaining.prefix(3)))
                if !self.expanded {
                    let extras = Array(remaining.dropFirst(3))
                    let topic: PackTopic = catalog.first?.topic == .entertainment ? .food : .entertainment
                    self.spotlight(topic, packs: Array(topic.packs(in: extras).prefix(3)))
                }
            }
        }
    }

    @ViewBuilder
    private func featured(_ pack: StarterPack?, heading: String) -> some View {
        if let pack {
            VStack(alignment: .leading, spacing: 12) {
                self.heading(heading)
                self.catalogButton(pack) {
                    FeaturedPack(document: pack.document, key: pack.id)
                }.padding(.horizontal, 20)
            }
        }
    }

    @ViewBuilder
    private func spotlight(_ topic: PackTopic, packs: [StarterPack]) -> some View {
        if !packs.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                self.heading(topic.heading)
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(packs) { pack in
                            self.catalogButton(pack) {
                                PackSpotlight(pack: pack)
                                    .containerRelativeFrame(.horizontal) { width, _ in
                                        if packs.count == 1 {
                                            return width
                                        }
                                        return width >= 580 ? (width - 12) / 2 : width * 0.8
                                    }
                            }
                        }
                    }.scrollTargetLayout()
                }.contentMargins(.horizontal, 20).scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
            }
        }
    }

    @ViewBuilder
    private func topicRows(_ packs: [StarterPack], query: String = "") -> some View {
        if !packs.isEmpty {
            LazyVStack(spacing: 0) {
                ForEach(packs) { pack in
                    if pack.id != packs.first?.id {
                        Divider()
                    }
                    self.row(pack, query: query)
                }
            }.padding(.horizontal, 20)
        }
    }

    private func row(_ pack: StarterPack, query: String) -> some View {
        HStack(spacing: 6) {
            self.catalogButton(pack) {
                CatalogRow(pack: pack, showsLevel: true, query: query).padding(.vertical, 12)
            }
            Button {
                self.action = .add(pack)
            } label: {
                Image(systemName: "plus").font(.body.bold()).frame(width: 50, height: 32)
                    .background(Color.secondary.opacity(0.14), in: .capsule).frame(minHeight: 44)
            }.buttonStyle(.borderless).accessibilityLabel(WordsKitStrings.Packs.add)
                .accessibilityValue(pack.document.title)
        }
    }

    private func catalogButton(_ pack: StarterPack, @ViewBuilder label: () -> some View) -> some View {
        CatalogButton(preview: { self.sheet = .starter(pack) }, add: { self.action = .add(pack) }, label: label)
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.title2, design: .rounded, weight: .bold)).accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 20)
    }
}
