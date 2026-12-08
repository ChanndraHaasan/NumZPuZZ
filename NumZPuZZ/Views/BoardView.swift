import SwiftUI

/// Square board that stays centered and 1:1 regardless of window size.
struct BoardView: View {
    let viewModel: GameViewModel

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let n = viewModel.board.dimension
            let padding = side * 0.04
            let spacing = side * 0.02
            let cell = (side - padding * 2 - spacing * CGFloat(n - 1)) / CGFloat(n)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: side * 0.05)
                    .fill(Theme.boardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: side * 0.05)
                            .strokeBorder(Theme.boardFrame, lineWidth: max(4, side * 0.018)))
                    .overlay(
                        RoundedRectangle(cornerRadius: side * 0.05)
                            .strokeBorder(Theme.gold.opacity(0.35), lineWidth: 1))
                    .shadow(color: .black.opacity(0.5), radius: 10, x: 0, y: 6)
                ForEach(Array(viewModel.board.tiles.enumerated()), id: \.element) { index, value in
                    if value != 0 {
                        let pos = viewModel.board.position(of: index)
                        TileView(value: value, isMovable: viewModel.board.canMove(tileAt: index)) {
                            withAnimation(Theme.slideAnimation) { viewModel.tapTile(at: index) }
                        }
                        .frame(width: cell, height: cell)
                        .offset(x: padding + CGFloat(pos.column) * (cell + spacing),
                                y: padding + CGFloat(pos.row) * (cell + spacing))
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.board)
        .accessibilityLabel(Text("Puzzle board"))
    }
}
