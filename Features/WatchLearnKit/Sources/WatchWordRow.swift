import SwiftUI
import WordModelKit

struct WatchWordRow: View {

    let word: Word

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(self.word.stage.color)
                .frame(width: 8, height: 8)
                .accessibilityLabel(self.word.stage.title)
            VStack(alignment: .leading, spacing: 0) {
                Text(self.word.term)
                    .font(.headline)
                Text(self.word.translation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

}
