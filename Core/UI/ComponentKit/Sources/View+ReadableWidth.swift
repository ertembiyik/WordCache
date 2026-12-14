public import SwiftUI

extension View {
    public func readableWidth(alignment: HorizontalAlignment = .center) -> some View {
        self.modifier(ReadableWidthModifier(alignment: Alignment(horizontal: alignment, vertical: .center)))
    }

    public func readableContentMargins() -> some View {
        self.modifier(ReadableContentMarginsModifier())
    }
}

private struct ReadableWidth: DynamicProperty {
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    #endif

    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 672

    var limit: CGFloat {
        #if os(iOS)
        guard self.horizontal == .regular, self.vertical != .compact else {
            return .infinity
        }
        #endif
        return self.width
    }
}

private struct ReadableWidthModifier: ViewModifier {
    let alignment: Alignment
    var readable = ReadableWidth()

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: self.readable.limit, alignment: self.alignment)
            .frame(maxWidth: .infinity)
    }
}

private struct ReadableContentMarginsModifier: ViewModifier {
    var readable = ReadableWidth()
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, max(0, (self.width - self.readable.limit) / 2), for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                self.width = width
            }
    }
}
