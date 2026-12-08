import SwiftUI

/// Modal celebration shown over the game once the puzzle is solved.
struct WinOverlayView: View {
    let moves: Int
    let elapsed: TimeInterval
    let improvement: BestScoreRecord.Improvement
    let onPlayAgain: () -> Void

    @FocusState private var buttonFocused: Bool
    @State private var appeared = false

    var body: some View {
        ZStack {
            // Frosted blur of the solved board, then a dim so the card stands out.
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color.black.opacity(0.55))
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: 16) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Theme.gold)
                    .shadow(color: .black.opacity(0.5), radius: 3, y: 2)
                    .scaleEffect(appeared ? 1 : 0.4)
                    .rotationEffect(.degrees(appeared ? 0 : -20))
                    .accessibilityHidden(true)

                Text("Puzzle Solved!")
                    .font(Theme.titleFont)
                    .foregroundStyle(Theme.gold)
                    .shadow(color: .black.opacity(0.6), radius: 2, y: 2)
                    .accessibilityAddTraits(.isHeader)

                HStack(spacing: 12) {
                    metric("Moves", "\(moves)", id: AccessibilityID.winMovesLabel)
                    metric("Time", TimeFormatter.string(from: elapsed), id: AccessibilityID.winTimeLabel)
                }

                if let text = Self.improvementText(improvement) {
                    Text(text)
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(Theme.cream)
                }

                Button("Play Again", action: onPlayAgain)
                    .buttonStyle(WoodButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .focused($buttonFocused)
                    .accessibilityHint("Starts a new shuffled puzzle")
                    .accessibilityIdentifier(AccessibilityID.playAgainButton)
            }
            .padding(28)
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 20).fill(Theme.panel)
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.gold.opacity(0.7), lineWidth: 2))
                    .shadow(color: .black.opacity(0.6), radius: 18, y: 8))
            .padding(24)
            .scaleEffect(appeared ? 1 : 0.85)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier(AccessibilityID.winOverlay)
        }
        .onAppear {
            withAnimation(Theme.overlayAnimation) { appeared = true }
            buttonFocused = true
        }
    }

    private func metric(_ title: String, _ value: String, id: String) -> some View {
        VStack(spacing: 2) {
            Text(title.uppercased())
                .font(.system(.caption2, design: .serif).weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(Theme.gold.opacity(0.85))
            Text(value)
                .font(.system(.title2, design: .serif).monospacedDigit().bold())
                .foregroundStyle(Theme.cream)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.darkWood.opacity(0.6)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier(id)
    }

    static func improvementText(_ improvement: BestScoreRecord.Improvement) -> String? {
        switch improvement {
        case [.moves, .time]: return "New best moves & time!"
        case .moves: return "New best moves!"
        case .time: return "New best time!"
        default: return nil
        }
    }
}
