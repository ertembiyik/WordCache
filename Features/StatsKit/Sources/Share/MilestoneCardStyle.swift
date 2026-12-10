import SwiftUI
import WordModelKit

/// One number, as large as the card allows, over what it counts.
struct MilestoneCardStyle: View {

    let card: StatsCard

    let number: Int

    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(self.card.language.titleWithFlag)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let caption = self.card.caption {
                Text(caption)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .opacity(0.55)
                    .padding(.top, 2)
            }

            Spacer(minLength: 0)

            Text(self.number, format: .number)
                .font(.system(size: 170, weight: .heavy, design: .rounded))
                .foregroundStyle(self.card.color)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(self.label)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .padding(.top, -14)

            Spacer(minLength: 0)

            Text(verbatim: "WordCache")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 28)
        .padding(.top, 54)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(.black)
        .environment(\.colorScheme, .dark)
    }

}
