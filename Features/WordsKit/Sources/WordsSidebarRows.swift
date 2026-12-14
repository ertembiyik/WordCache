#if os(macOS)
import ComponentKit
import OSLog
import SQLiteData
public import SwiftUI
import WordModelKit

/// The Mac sidebar's rows, each a filter on the words with its count: All with the stages under it, and the archive
/// beside it, as archived words are not among All. They tag themselves with the `WordsFilter` the sidebar selects.
public struct WordsSidebarRows: View {

    @AppStorage("words.source") private var source = WordSource.all
    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordCountsRequest.Value()

    @State private var isAllExpanded = true

    public init() { }

    public var body: some View {
        Group {
            DisclosureGroup(isExpanded: self.$isAllExpanded) {
                ForEach(Stage.allCases, id: \.self) { stage in
                    Label {
                        Text(stage.title)
                    } icon: {
                        StageIcon(stage: stage)
                            .scaleEffect(0.8)
                    }
                    .badge(self.response.counts[stage] ?? 0)
                    .tag(WordsFilter.stage(stage))
                }
            } label: {
                Label(WordsKitStrings.Words.all, systemImage: "list.clipboard")
                    .badge(self.response.counts.values.reduce(0, +))
                    .tag(WordsFilter.all)
            }

            Label(WordsKitStrings.Words.archived, systemImage: "archivebox")
                .badge(self.response.archivedCount)
                .tag(WordsFilter.archived)
        }
        .task(id: self.settings.map { WordCountsRequest(language: $0.selectedLanguage, source: self.source) }) {
            guard let language = self.settings?.selectedLanguage else {
                return
            }

            do {
                try await self.$response.load(WordCountsRequest(language: language, source: self.source))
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
