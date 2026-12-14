#if os(macOS)
import ComponentKit
import OSLog
import SQLiteData
public import SwiftUI
import WordModelKit

public struct WordsFilterPicker: View {

    private let compact: Bool

    @Binding private var selection: WordsFilter
    @AppStorage("words.source") private var source = WordSource.all
    @FetchOne(AppSettings.find()) private var settings: AppSettings?

    @Fetch private var response = WordCountsRequest.Value()

    public init(selection: Binding<WordsFilter>, compact: Bool) {
        self.compact = compact
        self._selection = selection
    }

    public var body: some View {
        Group {
            if self.compact {
                self.picker.pickerStyle(.menu)
            } else {
                self.picker.pickerStyle(.segmented)
            }
        }
        .task(id: self.settings.map { WordCountsRequest(language: $0.selectedLanguage, source: self.source) }) {
            guard let language = self.settings?.selectedLanguage else {
                return
            }

            do {
                try await self.$response.load(WordCountsRequest(language: language, source: self.source))
            } catch {
                Logger.words.notice("Couldn't count words for the filter: \(error, privacy: .public)")
            }
        }
    }

    private var picker: some View {
        Picker(selection: self.$selection) {
            Text("\(WordsKitStrings.Words.all) \(self.response.counts.values.reduce(0, +))")
                .tag(WordsFilter.all)
            ForEach(Stage.allCases, id: \.self) { stage in
                Text("\(stage.title) \(self.response.counts[stage] ?? 0)")
                    .tag(WordsFilter.stage(stage))
            }
            Text("\(WordsKitStrings.Words.archived) \(self.response.archivedCount)")
                .tag(WordsFilter.archived)
        } label: {
            Text(WordsKitStrings.Words.title)
        }
        .labelsHidden()
    }

}

extension Logger {

    fileprivate static let words = Logger(subsystem: "com.ertembiyik.WordCache", category: "words")

}
#endif
