#if os(macOS)
import ComponentKit
import OSLog
import SQLiteData
public import SwiftUI
import WordModelKit

/// The Mac sidebar's rows for words: all of them, each stage with its glyph, and the archive, each with its count.
/// The app owns the sidebar and its selection, so it says what selecting a row means.
public struct WordsSidebarRows<Selection: Hashable>: View {

    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordCountsRequest.Value()

    private let selection: (WordsFilter) -> Selection

    public init(selection: @escaping (WordsFilter) -> Selection) {
        self.selection = selection
    }

    public var body: some View {
        Group {
            Label(WordsKitStrings.Words.all, systemImage: "list.clipboard")
                .badge(self.response.counts.values.reduce(0, +))
                .tag(self.selection(.all))

            ForEach(Stage.allCases, id: \.self) { stage in
                Label {
                    Text(stage.title)
                } icon: {
                    StageIcon(stage: stage)
                        .scaleEffect(0.8)
                }
                .badge(self.response.counts[stage] ?? 0)
                .tag(self.selection(.stage(stage)))
            }

            Label(WordsKitStrings.Words.archived, systemImage: "archivebox")
                .badge(self.response.archivedCount)
                .tag(self.selection(.archived))
        }
        .task(id: self.settings?.selectedLanguage) {
            guard let language = self.settings?.selectedLanguage else {
                return
            }

            do {
                try await self.$response.load(WordCountsRequest(language: language))
            } catch {
                Logger.words.notice("Couldn't count words for the sidebar: \(error, privacy: .public)")
            }
        }
    }

}

extension Logger {

    fileprivate static let words = Logger(subsystem: "com.ertembiyik.WordCache", category: "words")

}
#endif
