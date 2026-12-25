public import SwiftUI

#if os(watchOS)
private typealias Strings = WatchLearnKitStrings.Common
#else
private typealias Strings = ComponentKitStrings.Common
#endif

/// Takes the place of content that couldn't be read, with a button to try again.
public struct LoadFailedView: View {

    private let retry: () -> Void

    public init(retry: @escaping () -> Void) {
        self.retry = retry
    }

    public var body: some View {
        ViewThatFits(in: .vertical) {
            self.content.fixedSize(horizontal: false, vertical: true)
            ScrollView { self.content }
        }
    }

    private var content: some View {
        ContentUnavailableView {
            Label(Strings.error, systemImage: "exclamationmark.triangle")
        } actions: {
            Button(Strings.retry, action: self.retry)
                .buttonStyle(.glass)
                .controlSize(.large)
        }
    }

}
