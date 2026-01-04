import SwiftUI

struct WordListCellView: View {

    private let word: Word

    private let isTranslationSpoilerOn: Bool

    init(word: Word, isTranslationSpoilerOn: Bool) {
        self.word = word
        self.isTranslationSpoilerOn = isTranslationSpoilerOn
    }

    var body: some View {
        HStack(spacing: 12) {

            VStack(alignment: .leading, spacing: 2) {
                Text(self.word.term)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.leading)
                    .lineLimit(1)
                    .foregroundStyle(.primary)

                Text(self.word.translation)
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .foregroundStyle(.tertiary)
                    .spoiler(isOn: self.isTranslationSpoilerOn)
            }

            Spacer(minLength: 12)

            ProgressRingView(progress: self.word.progress)
        }
        .padding(.vertical, 6)
    }

}
