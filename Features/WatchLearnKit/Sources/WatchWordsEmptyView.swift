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
            PlaceholderView(
                .add,
                title: WatchLearnKitStrings.Learn.Empty.title,
                description: WatchLearnKitStrings.Learn.Empty.description,
            )
        }
    }

}
