import ComponentKit
import LearningKit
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
    @State private var sheet: Sheet?
    private let title: String
    private let study: (UUID) -> Study

    private enum Sheet: Identifiable {
        case starter(StarterPack)
        case create
        var id: String {
            switch self {
            case .starter(let pack): pack.id
            case .create: "create"
            }
        }
    }

    public init(title: String, path: Binding<[PackDestination]>, @ViewBuilder study: @escaping (UUID) -> Study) {
        self.title = title
        self._path = path
        self.study = study
    }

    private func starters(_ settings: AppSettings) -> [StarterPack] {
        StarterPack.offered(learn: settings.selectedLanguage, speak: settings.translationLanguage).filter { starter in
            let document = starter.document
            return !self.packs.contains { row in
                let pack = row.pack
                return pack.starterKey == starter.id && pack.learn == document.learn && pack.speak == document.speak
            }
        }
    }

    public var body: some View {
        NavigationStack(path: self.$path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if !self.packs.isEmpty {
                        self.heading(WordsKitStrings.Packs.yours)
                        LazyVGrid(columns: self.columns, spacing: 14) {
                            ForEach(self.packs, id: \.pack.id) { row in
                                Button { self.path.append(.pack(row.pack.id)) } label: {
                                    PackTile(
                                        tint: row.pack.coverTint,
                                        title: row.pack.title,
                                        word: row.cover,
                                        count: row.total,
                                        mastered: row.mastered,
                                        byline: row.pack.author.map { WordsKitStrings.Packs.from($0) },
                                    )
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    if let settings = self.settings {
                        let starters = self.starters(settings)
                        if !starters.isEmpty {
                            self.heading(WordsKitStrings.Packs.starters)
                            LazyVGrid(columns: self.columns, spacing: 14) {
                                ForEach(starters) { starter in
                                    Button { self.sheet = .starter(starter) } label: {
                                        PackTile(
                                            tint: PackTile.tint(for: starter.id),
                                            title: starter.document.title,
                                            word: starter.document.cards.first?.word,
                                            count: starter.document.cards.count,
                                        )
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }.padding(.horizontal, 20).padding(.bottom, 20).readableWidth()
            }
            .softEdges().navigationTitle(self.title)
            .toolbar {
                ToolbarItem(placement: .barTrailing) { Button(
                    WordsKitStrings.Packs.create,
                    systemImage: "plus.rectangle.on.rectangle",
                ) { self.sheet = .create }.disabled(self.settings == nil) }
            }
            .navigationDestination(for: PackDestination.self) { destination in
                switch destination {
                case .pack(let id): PackPage(id: id) { self.path.append(.study(id)) }
                case .study(let id): self.study(id)
                }
            }
            .sheet(item: self.$sheet) { sheet in
                switch sheet {
                case .starter(let starter):
                    PackImportView(document: starter.document, starterKey: starter.id) { self.path.append(.pack($0)) }
                case .create:
                    if let settings = self.settings {
                        PackEditor(learn: settings.selectedLanguage.id, speak: settings.translationLanguage.id) {
                            self.path.append(.pack($0))
                        }
                    }
                }
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.title2, design: .rounded, weight: .bold)).padding(.top, 12)
    }

    private var columns: [GridItem] {
        [.init(.adaptive(minimum: self.typeSize.isAccessibilitySize ? 260 : 138), spacing: 12, alignment: .top)]
    }
}

extension WordPack {
    var coverTint: CardTint {
        PackTile.tint(for: self.starterKey ?? self.title)
    }
}
