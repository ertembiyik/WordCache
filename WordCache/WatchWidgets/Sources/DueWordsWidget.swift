import SwiftUI
import WidgetKit

/// The complication: how many words wait for review. A tap opens the Watch app, which opens on today's practice.
@main
struct DueWordsWidget: Widget {

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DueWords", provider: DueWordsProvider()) { entry in
            DueWordsView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName(WordCacheWatchWidgetsStrings.Widget.name)
        .description(WordCacheWatchWidgetsStrings.Widget.description)
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }

}
