import SwiftUI

struct TileView: View {
    let value: Int
    let isMovable: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GeometryReader { geo in
                let radius = geo.size.width * 0.12
                RoundedRectangle(cornerRadius: radius)
                    .fill(Theme.tile)
                    .overlay(RoundedRectangle(cornerRadius: radius).fill(Theme.grain))
                    .overlay(
                        RoundedRectangle(cornerRadius: radius)
                            .strokeBorder(Theme.gold.opacity(0.75), lineWidth: 2))
                    .overlay(
                        RoundedRectangle(cornerRadius: radius)
                            .inset(by: 3)
                            .strokeBorder(Theme.darkWood.opacity(0.25), lineWidth: 1))
                    .overlay(
                        Text("\(value)")
                            .font(.system(size: geo.size.width * 0.46, weight: .bold, design: .serif))
                            .foregroundStyle(Theme.tileText)
                            .shadow(color: Theme.cream.opacity(0.6), radius: 0, x: 0, y: 1))
                    .shadow(color: .black.opacity(0.45), radius: 4, x: 0, y: 3)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.tile(value))
        .accessibilityLabel("Tile \(value)")
        .accessibilityHint(isMovable ? "Slides into the empty space" : "Not next to the empty space")
    }
}
