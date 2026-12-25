import SwiftUI

/// The tick a share button shows for a moment after it copied or saved a card.
@MainActor
@Observable
final class ShareConfirmation {

    enum Action {
        case copied
        case saved
    }

    private(set) var action: Action?

    @ObservationIgnored private(set) var clearing: Task<Void, Never>?

    @ObservationIgnored private let wait: @Sendable () async -> Void

    init(wait: @escaping @Sendable () async -> Void = { try? await Task.sleep(for: .seconds(1.5)) }) {
        self.wait = wait
    }

    func show(_ action: Action) {
        withAnimation(.snappy) {
            self.action = action
        }
        self.clearing?.cancel()
        self.clearing = Task {
            await self.wait()
            guard !Task.isCancelled else {
                return
            }

            withAnimation(.snappy) {
                self.action = nil
            }
        }
    }

}
