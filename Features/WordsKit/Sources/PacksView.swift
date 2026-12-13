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
    private let study: (UUID, PackSuggestion) -> Study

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

    public init(title: String, path: Binding<[PackDestination]>, @ViewBuilder study: @escaping (UUID, PackSuggestion) -> Study) {
        self.title = title
        self._path = path
        self.study = study
    }

    private func suggestion(_ id: UUID) -> PackSuggestion {
        PackSuggestion(id: id) { self.sheet = .starter($0) }
    }

    public var body: some View {
        NavigationStack(path: self.$path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    if !self.packs.isEmpty {
                        self.library
                    }
                    if let settings = self.settings {
                        let discovery = PackDiscovery(
                            learn: settings.selectedLanguage,
                            speak: settings.translationLanguage,
                            rows: self.packs,
                        )
                        let available = discovery.remaining
                        self.featured(discovery.featured)
                        self.collection(WordsKitStrings.Packs.intermediate, packs: available.filter { $0.level == .intermediate })
                        self.collection(WordsKitStrings.Packs.advanced, packs: available.filter { $0.level == .advanced })
                        self.collection(WordsKitStrings.Packs.starters, packs: available.filter { $0.level == .starter })
                    }
                }.padding(.vertical, 12).readableWidth()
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
                case .pack(let id): PackPage(id: id, suggestion: self.suggestion(id)) { self.path.append(.study(id)) }
                case .study(let id): self.study(id, self.suggestion(id))
                }
            }
            .sheet(item: self.$sheet) { sheet in
                switch sheet {
                case .starter(let starter):
                    PackImportView(document: starter.document, starterKey: starter.id) { self.path = [.pack($0)] }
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

    private var library: some View {
        VStack(alignment: .leading, spacing: 12) {
            self.heading(WordsKitStrings.Packs.yours)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(self.packs, id: \.pack.id) { row in
                        Button { self.path.append(.pack(row.pack.id)) } label: {
                            PackTile(
                                starterKey: row.pack.starterKey,
                                title: row.pack.title,
                                count: row.total,
                                color: row.pack.color,
                                icon: row.pack.icon,
                                mastered: row.mastered,
                            )
                            .containerRelativeFrame(.horizontal, count: self.typeSize.isAccessibilitySize ? 2 : 3, spacing: 12)
                        }.buttonStyle(.plain)
                    }
                }.scrollTargetLayout()
            }.contentMargins(.horizontal, 12).scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
        }
    }

    @ViewBuilder
    private func featured(_ packs: [StarterPack]) -> some View {
        if !packs.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                self.heading(WordsKitStrings.Packs.forYou)
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(packs) { pack in
                            Button { self.sheet = .starter(pack) } label: {
                                FeaturedPack(document: pack.document, key: pack.id)
                                    .containerRelativeFrame(.horizontal) { width, _ in
                                        if packs.count == 1 {
                                            return width
                                        }
                                        return width >= 580 ? (width - 12) / 2 : width - 24
                                    }
                            }.buttonStyle(.plain)
                        }
                    }.scrollTargetLayout()
                }.contentMargins(.horizontal, 20).scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
            }
        }
    }

    @ViewBuilder
    private func collection(_ heading: String, packs: [StarterPack]) -> some View {
        if !packs.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                self.heading(heading).padding(.bottom, 4)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 16) {
                        ForEach(Array(stride(from: 0, to: packs.count, by: 3)), id: \.self) { start in
                            VStack(spacing: 0) {
                                ForEach(packs.dropFirst(start).prefix(3)) { pack in
                                    if pack.id != packs[start].id {
                                        Divider().padding(.leading, 84)
                                    }
                                    Button { self.sheet = .starter(pack) } label: {
                                        CatalogRow(pack: pack).padding(.vertical, 12)
                                    }.buttonStyle(.plain)
                                }
                            }
                            .containerRelativeFrame(.horizontal) { width, _ in
                                if packs.count <= 3 {
                                    return width
                                }
                                return width >= 580 ? (width - 16) / 2 : width - 32
                            }
                        }
                    }.scrollTargetLayout()
                }.contentMargins(.horizontal, 20).scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.title2, design: .rounded, weight: .bold)).accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 20)
    }
}
