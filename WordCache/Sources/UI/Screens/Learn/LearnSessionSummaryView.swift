import SwiftUI
import UniversalGlass

struct LearnSessionSummaryView: View {

    let score: Int
    let total: Int
    let message: String
    let onPlayAgain: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("\(self.score)/\(self.total)")
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(self.message)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            Button {
                self.onPlayAgain()
            } label: {
                Text("Play next game")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 20)
                    .fixedSize()
            }
            .universalGlassButtonStyle()
            .padding(.top, 16)

            Spacer()
        }
    }

}
