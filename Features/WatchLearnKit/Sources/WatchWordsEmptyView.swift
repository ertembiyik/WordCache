import SwiftUI

/// No words on the Watch: either iCloud is still bringing them, or there are none to bring.
struct WatchWordsEmptyView: View {

    let isLoading: Bool

    var body: some View {
        if self.isLoading {
            VStack(spacing: 8) {
                ProgressView()
                Text(WatchLearnKitStrings.Words.loading)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal)
        } else {
            ContentUnavailableView(
                WatchLearnKitStrings.Learn.Empty.title,
                systemImage: "doc.append",
                description: Text(WatchLearnKitStrings.Learn.Empty.description),
            )
        }
    }

}
