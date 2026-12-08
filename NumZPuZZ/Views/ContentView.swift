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
                    let direction: MoveDirection
                    switch press.key {
                    case .upArrow: direction = .up
                    case .downArrow: direction = .down
                    case .leftArrow: direction = .left
                    default: direction = .right
                    }
                    withAnimation(Theme.slideAnimation) { viewModel.move(direction) }
                    return .handled
                }

            HStack {
                if viewModel.isWon {
                    Text("Solved in \(viewModel.moves) moves!")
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

    private var bestText: String {
        guard let best = viewModel.bestScore else { return "—" }
        return "\(best.moves) · \(TimeFormatter.string(from: best.elapsedSeconds))"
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
