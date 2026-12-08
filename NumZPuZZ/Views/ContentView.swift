import SwiftUI

struct ContentView: View {
    @State private var viewModel = GameViewModel()
    @FocusState private var boardFocused: Bool

    var body: some View {
        VStack(spacing: 18) {
            header

            BoardView(viewModel: viewModel)
                .focusable()
                .focused($boardFocused)
                .focusEffectDisabled(false)
                .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
                    guard let direction = MoveDirection(arrowKey: press.key) else { return .ignored }
                    withAnimation(Theme.slideAnimation) { viewModel.move(direction) }
                    return .handled
                }

            footer
        }
        .padding(24)
        .frame(minWidth: 380, minHeight: 540)
        .background(Theme.windowBackground.ignoresSafeArea())
        .onAppear { boardFocused = true }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 12) {
            Text("NumZPuZZ")
                .font(Theme.titleFont)
                .foregroundStyle(Theme.gold)
                .shadow(color: .black.opacity(0.6), radius: 2, x: 0, y: 2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(AccessibilityID.titleLabel)

            HStack(spacing: 10) {
                stat("Best", bestText, accessibilityValue: bestAccessibilityText, id: AccessibilityID.bestScoreLabel)
                stat("Moves", "\(viewModel.moves)", id: AccessibilityID.movesLabel)
                stat("Time", TimeFormatter.string(from: viewModel.elapsed), id: AccessibilityID.timerLabel)
            }
        }
    }

    private func stat(_ title: String, _ value: String, accessibilityValue: String? = nil, id: String) -> some View {
        VStack(spacing: 2) {
            Text(title.uppercased())
                .font(.system(.caption2, design: .serif).weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(Theme.gold.opacity(0.85))
            Text(value)
                .font(.system(.title3, design: .serif).monospacedDigit().bold())
                .foregroundStyle(Theme.cream)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10).fill(Theme.panel)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.darkWood, lineWidth: 1.5))
                .shadow(color: .black.opacity(0.35), radius: 3, y: 2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(accessibilityValue ?? value)
        .accessibilityIdentifier(id)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 10) {
            Text(viewModel.isWon ? winMessage : " ")
                .font(.system(.headline, design: .serif))
                .foregroundStyle(Theme.gold)
                .multilineTextAlignment(.center)
                .accessibilityHidden(!viewModel.isWon)

            HStack(spacing: 14) {
                Button("Restart") {
                    withAnimation(Theme.slideAnimation) { viewModel.restart() }
                    boardFocused = true
                }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(viewModel.moves == 0)
                .accessibilityHint("Replays this puzzle from its starting layout")
                .accessibilityIdentifier(AccessibilityID.restartButton)

                Button("New Game") {
                    withAnimation(Theme.slideAnimation) { viewModel.newGame() }
                    boardFocused = true
                }
                .keyboardShortcut("n", modifiers: .command)
                .accessibilityHint("Shuffles a new puzzle")
                .accessibilityIdentifier(AccessibilityID.newGameButton)
            }
            .buttonStyle(WoodButtonStyle())
        }
    }

    private var winMessage: String {
        let base = "Solved in \(viewModel.moves) moves!"
        switch viewModel.lastImprovement {
        case [.moves, .time]: return base + " New best moves & time!"
        case .moves: return base + " New best moves!"
        case .time: return base + " New best time!"
        default: return base
        }
    }

    private var bestText: String {
        guard let best = viewModel.bestRecord else { return "—" }
        return "\(best.minMoves) · \(TimeFormatter.string(from: best.fastestSeconds))"
    }

    private var bestAccessibilityText: String {
        guard let best = viewModel.bestRecord else { return "No record yet" }
        return "\(best.minMoves) moves, fastest \(TimeFormatter.string(from: best.fastestSeconds))"
    }
}
