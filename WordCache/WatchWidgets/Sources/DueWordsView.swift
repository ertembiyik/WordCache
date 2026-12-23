import SwiftUI
import WidgetKit

struct DueWordsView: View {

    let entry: DueWordsEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch self.family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    self.mark
                }
                .widgetLabel(self.sentence)

            case .accessoryCorner:
                self.mark
                    .widgetLabel(self.sentence)

            case .accessoryInline:
                Label(self.sentence, systemImage: self.symbol)

            default:
                VStack(alignment: .leading, spacing: 2) {
                    Label {
                        Text(verbatim: "WordCache")
                    } icon: {
                        Image(systemName: self.symbol)
                    }
                    .font(.headline)
                    .foregroundStyle(self.tint)
                    .widgetAccentable()
                    Text(self.sentence)
                    if self.entry.count == 0, let next = self.entry.nextReviewAt {
                        Text(WordCacheWatchWidgetsStrings.Widget.nextReview(next.formatted(.relative(presentation: .named))))
                            .foregroundStyle(.secondary)
                    }
                }
                .fontDesign(.rounded)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .widgetURL(URL(string: "wordcache://learn"))
    }

    /// The number while words wait, a tick when none does.
    @ViewBuilder
    private var mark: some View {
        if let count = self.entry.count, count > 0 {
            Text(count, format: .number)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .minimumScaleFactor(0.6)
                .foregroundStyle(self.tint)
                .widgetAccentable()
        } else {
            Image(systemName: self.symbol)
                .font(.title3.weight(.bold))
                .foregroundStyle(self.tint)
                .widgetAccentable()
        }
    }

    private var sentence: String {
        guard let count = self.entry.count else {
            return "WordCache"
        }

        return count > 0 ? WordCacheWatchWidgetsStrings.Widget.count(count) : WordCacheWatchWidgetsStrings.Widget.caughtUp
    }

    private var symbol: String {
        self.entry.count == 0 ? "checkmark.seal" : "rectangle.portrait.on.rectangle.portrait.angled"
    }

    /// Orange while words wait (the learning colour), green when caught up (mastered).
    private var tint: Color {
        (self.entry.count ?? 0) > 0 ? .orange : .green
    }

}
