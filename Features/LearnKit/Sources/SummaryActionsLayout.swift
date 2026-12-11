import SwiftUI

/// The summary's buttons side by side, one under another when the row is too wide; an empty one takes no spacing.
struct SummaryActionsLayout: Layout {

    private static let spacing: CGFloat = 12

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout Void) -> CGSize {
        let sizes = self.sizes(of: subviews)
        let gaps = Self.spacing * CGFloat(max(sizes.count - 1, 0))

        guard self.isRow(sizes, in: proposal.width) else {
            return CGSize(width: sizes.map(\.width).max() ?? 0, height: sizes.map(\.height).reduce(gaps, +))
        }

        return CGSize(width: sizes.map(\.width).reduce(gaps, +), height: sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache _: inout Void) {
        let visible = subviews.filter { $0.sizeThatFits(.unspecified).width > 0 }
        let isRow = self.isRow(self.sizes(of: subviews), in: proposal.width)
        var offset: CGFloat = 0

        for subview in visible {
            let size = subview.sizeThatFits(.unspecified)

            if isRow {
                subview.place(at: CGPoint(x: bounds.minX + offset, y: bounds.midY), anchor: .leading, proposal: .unspecified)
                offset += size.width + Self.spacing
            } else {
                subview.place(at: CGPoint(x: bounds.midX, y: bounds.minY + offset), anchor: .top, proposal: .unspecified)
                offset += size.height + Self.spacing
            }
        }
    }

    private func sizes(of subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }.filter { $0.width > 0 }
    }

    private func isRow(_ sizes: [CGSize], in width: CGFloat?) -> Bool {
        let row = sizes.map(\.width).reduce(Self.spacing * CGFloat(max(sizes.count - 1, 0)), +)
        return row <= (width ?? .infinity)
    }

}
