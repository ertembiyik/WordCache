import ComponentKit
import SQLiteData
public import SwiftUI
public import WordModelKit

/// Words taken out of practice. Restoring one starts it over as new.
public struct ArchivedWordsView: View {

    @FetchAll private var words: [Word]
    @State private var localSelecting = false
    private let externalSelecting: Binding<Bool>?

    public init(language: Locale.Language) {
        self.init(language: language, source: .all)
    }

    init(language: Locale.Language, source: WordSource, isSelecting: Binding<Bool>? = nil) {
        self
            ._words = FetchAll(source.words(in: language).where { $0.isArchived.eq(true) }
                .order { $0.updatedAt.desc() })
        self.externalSelecting = isSelecting
    }

    private var isSelecting: Binding<Bool> {
        self.externalSelecting ?? self.$localSelecting
    }

    public var body: some View {
        let selecting = self.isSelecting.wrappedValue
        WordList(words: self.words, archived: true, isSelecting: self.isSelecting) { }
            .overlay {
                if self.words.isEmpty, !self.$words.isLoading {
                    PlaceholderView(
                        .empty,
                        title: WordsKitStrings.Words.Empty.Archived.title,
                        description: WordsKitStrings.Words.Empty.Archived.description,
                    )
                    .padding(.horizontal, 24)
                }
            }
            .softEdges()
            .navigationTitle(selecting ? "" : WordsKitStrings.Words.archived)
            .inlineNavigationTitle()
            #if os(iOS)
            .navigationBarBackButtonHidden(selecting)
            #endif
    }
}
