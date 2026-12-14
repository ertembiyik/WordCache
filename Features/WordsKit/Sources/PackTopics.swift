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
        return Button {
            self.selection = selected ? nil : topic
            Haptics.selection()
        } label: {
            HStack(spacing: 7) {
                if let topic {
                    Image(systemName: topic.symbol)
                        .foregroundStyle(selected ? Color.systemBackground : topic.tint)
                        .accessibilityHidden(true)
                }
                Text(topic?.title ?? WordsKitStrings.Words.all)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(selected ? Color.systemBackground : Color.primary)
            .padding(.horizontal, 15).padding(.vertical, 10)
            .background(selected ? Color.primary : Color.secondary.opacity(0.17), in: .capsule)
            .frame(minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
