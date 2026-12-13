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
        StarterPack.discover(learn: settings.selectedLanguage, speak: settings.translationLanguage).filter { starter in
            let document = starter.document
            return !self.packs.contains { row in
                StarterPack.matches(row.pack, key: starter.id, learn: document.learn, speak: document.speak)
            }
        }
    }

    public var body: some View {
        NavigationStack(path: self.$path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    if !self.packs.isEmpty {
                        self.library
                    }
                    if let settings = self.settings {
                        let available = self.starters(settings)
                        self.featured(available.filter { $0.level == .intermediate })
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
                self.heading(WordsKitStrings.Packs.intermediate)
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
                ForEach(packs) { pack in
                    if pack.id != packs.first?.id {
                        Divider().padding(.leading, 90)
                    }
                    Button { self.sheet = .starter(pack) } label: {
                        HStack(spacing: 16) {
                            PackCover(starterKey: pack.id, title: pack.document.title).frame(width: 74)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(pack.document.title).font(.system(.headline, design: .rounded))
                                if pack.level == .advanced, let card = pack.document.cards.first {
                                    Text(card.word).font(.subheadline).foregroundStyle(.secondary)
                                    Text(card.translation).font(.caption).foregroundStyle(.secondary)
                                } else {
                                    Text(pack.document.cards.prefix(3).map(\.word).joined(separator: " · "))
                                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                                }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        .multilineTextAlignment(.leading)
                        .padding(.vertical, 12).contentShape(.rect)
                    }.buttonStyle(.plain)
                }.padding(.horizontal, 20)
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(.title2, design: .rounded, weight: .bold)).accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 20)
    }
}
