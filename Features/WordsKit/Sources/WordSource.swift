import ComponentKit
import Foundation
import SQLiteData
import SwiftUI
import WordModelKit

nonisolated enum WordSource: RawRepresentable, Hashable {
    case all
    case personal
    case packs
    case pack(UUID)

    init?(rawValue: String) {
        switch rawValue {
        case "all": self = .all
        case "personal": self = .personal
        case "packs": self = .packs
        default:
            guard let id = UUID(uuidString: rawValue) else {
                return nil
            }
            self = .pack(id)
        }
    }

    var rawValue: String {
        switch self {
        case .all: "all"
        case .personal: "personal"
        case .packs: "packs"
        case .pack(let id): id.uuidString
        }
    }

    func words(in language: Locale.Language) -> Where<Word> {
        let words = Word.where { $0.sourceLanguage.eq(language) }
        return switch self {
        case .all: words
        case .personal: words.where { $0.packID.is(nil) }
        case .pack(let id): words.where { $0.packID.eq(id) }
        case .packs: words.where { $0.packID.isNot(nil) }
        }
    }

}

struct WordSourceMenu: View {
    @Binding var source: WordSource
    let language: Locale.Language?
    @FetchAll(WordPack.order { $0.title }) private var packs: [WordPack]

    private var matching: [WordPack] {
        self.packs.filter { Locale.Language(identifier: $0.learn).id == self.language?.id }
    }

    private var title: String {
        switch self.source {
        case .all: WordsKitStrings.Words.allWords
        case .personal: WordsKitStrings.Packs.myWords
        case .packs: WordsKitStrings.Words.fromPacks
        case .pack(let id): self.matching.first { $0.id == id }?.title ?? WordsKitStrings.Words.allWords
        }
    }

    var body: some View {
        Menu {
            Picker(WordsKitStrings.Words.title, selection: self.$source) {
                Text(WordsKitStrings.Words.allWords).tag(WordSource.all)
                Text(WordsKitStrings.Packs.myWords).tag(WordSource.personal)
                Text(WordsKitStrings.Words.fromPacks).tag(WordSource.packs)
                if !self.matching.isEmpty {
                    Section(WordsKitStrings.Words.yourPacks) {
                        ForEach(self.matching) { pack in
                            PackMenuLabel(pack: pack).tag(WordSource.pack(pack.id))
                        }
                    }
                }
            }.pickerStyle(.inline)
        } label: {
            Label(
                self.title,
                systemImage: self.source == .all
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill",
            )
        }
        .help(self.title)
        .onChange(of: self.availableIDs, initial: true) { _, ids in
            if let ids, case .pack(let id) = self.source, !ids.contains(id) {
                self.source = .all
            }
        }
    }

    private var availableIDs: [UUID]? {
        guard self.language != nil, !self.$packs.isLoading, self.$packs.loadError == nil else {
            return nil
        }
        return self.matching.map(\.id)
    }
}
