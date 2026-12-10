public import SwiftUI

extension View {

    /// Soft edge effects under the bars: iOS 27 draws hard ones by default.
    public func softEdges() -> some View {
        self.scrollEdgeEffectStyle(.soft, for: .all)
    }

}
