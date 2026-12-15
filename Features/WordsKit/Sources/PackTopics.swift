import ComponentKit
import LearningKit
import SwiftUI

struct PackTopics: View {
    @Binding var selection: PackTopic?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                self.chip(nil)
                ForEach(PackTopic.allCases, id: \.self) { topic in
                    self.chip(topic)
                }
            }
        }.contentMargins(.horizontal, 20).scrollIndicators(.hidden)
    }

    private func chip(_ topic: PackTopic?) -> some View {
        let selected = self.selection == topic
        return PackFilterChip(
            topic?.title ?? WordsKitStrings.Words.all,
            symbol: topic?.symbol,
            tint: topic?.tint ?? .primary,
            selected: selected,
        ) {
            self.selection = selected ? nil : topic
        }
    }
}
