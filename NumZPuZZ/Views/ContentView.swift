import SwiftUI

struct ContentView: View {
    @State private var viewModel = GameViewModel()
    @FocusState private var boardFocused: Bool

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 24) {
                stat("Moves", "\(viewModel.moves)", id: AccessibilityID.movesLabel)
                stat("Time", TimeFormatter.string(from: viewModel.elapsed), id: AccessibilityID.timerLabel)
                stat("Best", bestText, id: AccessibilityID.bestScoreLabel)
            }

            BoardView(viewModel: viewModel)
                .focusable()
                .focused($boardFocused)
                .focusEffectDisabled(false)
                .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
                    guard let direction = MoveDirection(arrowKey: press.key) else { return .ignored }
                    withAnimation(Theme.slideAnimation) { viewModel.move(direction) }
                    return .handled
                }

            HStack {
                if viewModel.isWon {
                    Text(winMessage)
                        .font(.headline)
                        .foregroundStyle(Theme.gold)
                }
                Spacer()
                Button("New Game") {
                    withAnimation(Theme.slideAnimation) { viewModel.newGame() }
                    boardFocused = true
                }
                .keyboardShortcut("n", modifiers: .command)
                .accessibilityIdentifier(AccessibilityID.newGameButton)
            }
        }
        .padding(20)
        .frame(minWidth: 360, minHeight: 460)
        .onAppear { boardFocused = true }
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

    private func stat(_ title: String, _ value: String, id: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.monospacedDigit().bold())
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }
}
