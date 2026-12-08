import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {
    private(set) var state: GameState
    private(set) var bestScore: ScoreRecord?
    private(set) var history: [ScoreRecord] = []

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let store: ScoreStore
    @ObservationIgnored private let now: () -> Date

    var board: Board { state.board }
    var moves: Int { state.moveCount }
    var elapsed: TimeInterval { state.elapsedSeconds }
    var isWon: Bool { state.isWon }

    init(board: Board = .shuffled(), store: ScoreStore = ScoreStore(), now: @escaping () -> Date = Date.init) {
        self.state = GameState(board: board)
        self.store = store
        self.now = now
        refreshScores()
    }

    func newGame() {
        stopTimer()
        state = .newGame(dimension: state.board.dimension)
    }

    /// Mouse/trackpad: slides the clicked tile if it is orthogonally adjacent to the empty cell.
    @discardableResult
    func tapTile(at index: Int) -> Bool {
        handle(state.moveTile(at: index, now: now()))
    }

    /// Keyboard: slides the tile adjacent to the empty cell in `direction`, if one exists.
    @discardableResult
    func move(_ direction: MoveDirection) -> Bool {
        handle(state.move(direction, now: now()))
    }

    private func handle(_ moved: Bool) -> Bool {
        guard moved else { return false }
        if state.isWon {
            finish()
        } else if timer == nil, state.isTimerRunning {
            startTimer()
        }
        return true
    }

    private func finish() {
        stopTimer()
        store.record(ScoreRecord(moves: state.moveCount, elapsedSeconds: state.elapsedSeconds,
                                 dimension: state.board.dimension, completedAt: now()))
        refreshScores()
    }

    private func refreshScores() {
        history = store.history(dimension: state.board.dimension)
        bestScore = store.best(dimension: state.board.dimension)
    }

    private func startTimer() {
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.state.tick(now: self.now())
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
