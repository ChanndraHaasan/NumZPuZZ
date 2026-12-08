import SwiftUI

struct TileView: View {
    let value: Int
    let isMovable: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: geo.size.width * 0.12)
                    .fill(Theme.tile)
                    .overlay(
                        RoundedRectangle(cornerRadius: geo.size.width * 0.12)
                            .strokeBorder(Theme.gold.opacity(0.7), lineWidth: 2))
                    .overlay(
                        Text("\(value)")
                            .font(.system(size: geo.size.width * 0.42, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.tileText))
                    .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.tile(value))
        .accessibilityLabel("Tile \(value)")
        .accessibilityHint(isMovable ? "Slides into the empty space" : "Not next to the empty space")
    }
}
