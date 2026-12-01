import SwiftUI

struct WrappingRowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrangeRows(maxWidth: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrangeRows(maxWidth: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.subviewIndices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var subviewIndices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrangeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let widthWithSubview = rows[rows.count - 1].width + (rows[rows.count - 1].subviewIndices.isEmpty ? 0 : spacing) + size.width
            if widthWithSubview > maxWidth, !rows[rows.count - 1].subviewIndices.isEmpty {
                rows.append(Row())
            }
            let isFirstInRow = rows[rows.count - 1].subviewIndices.isEmpty
            rows[rows.count - 1].subviewIndices.append(index)
            rows[rows.count - 1].width += (isFirstInRow ? 0 : spacing) + size.width
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}
