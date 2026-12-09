import SwiftUI

extension View {

    /// Hidden until `shownCount` passes `index`, then fades in while rising into place.
    func staggered(_ index: Int, shownCount: Int) -> some View {
        self
            .opacity(index < shownCount ? 1 : 0)
            .offset(y: index < shownCount ? 0 : 8)
    }

    /// Counts `shownCount` up to `count`, one item after another, once the page has slid in.
    func staggerTask(count: Int, shownCount: Binding<Int>) -> some View {
        self.task {
            for shown in 1...max(count, 1) {
                try? await Task.sleep(for: .milliseconds(shown == 1 ? 350 : 140))
                withAnimation(.smooth(duration: 0.3)) {
                    shownCount.wrappedValue = shown
                }
            }
        }
    }

}
