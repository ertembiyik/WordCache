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
    @Environment(\.colorScheme) private var scheme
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
                        ForEach(self.packs, id: \.pack.id) { row in
                            Button { self.path.append(.pack(row.pack.id)) } label: {
                                self.tile(row)
                            }.buttonStyle(.plain)
                        }
                    }
                    if let settings = self.settings {
                        let starters = self.starters(settings)
                        if !starters.isEmpty {
                            self.heading(WordsKitStrings.Packs.starters)
                            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                                ForEach(starters) { starter in
                                    Button { self.sheet = .starter(starter) } label: {
                                        PackTile(key: starter.id, title: starter.document.title)
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        Button(WordsKitStrings.Packs.create, systemImage: "plus") { self.sheet = .create }
                            .font(.headline).buttonStyle(.borderless).frame(minHeight: 44)
                    }
                }.padding(.horizontal, 20).padding(.bottom, 20).readableWidth()
            }
            .navigationTitle(self.title)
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
        Text(text).font(.subheadline.weight(.medium)).textCase(.uppercase).foregroundStyle(.secondary).padding(.top, 12)
    }

    private func tile(_ row: PacksRequest.Row) -> some View {
        let tint = row.pack.starterKey.map(PackTile.tint) ?? CardTint(id: row.pack.id)
        return VStack(alignment: .leading, spacing: 8) {
            Text(row.pack.title).font(.system(.title3, design: .rounded, weight: .bold))
            HStack {
                if let author = row.pack.author {
                    Text(WordsKitStrings.Packs.from(author))
                }
                Text(ComponentKitStrings.Pack.words(row.total))
                Text(ComponentKitStrings.Pack.mastered(row.mastered))
            }.font(.subheadline).foregroundStyle(.secondary)
            ProgressView(value: Double(row.mastered), total: Double(max(row.total, 1))).tint(.primary)
        }.padding(18).background(tint.fill(for: self.scheme), in: .rect(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.35), lineWidth: 3) }
    }
}
