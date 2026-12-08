import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {
    private(set) var state: GameState
    private(set) var bestScore: ScoreRecord?
    private(set) var bestRecord: BestScoreRecord?
    /// Best metrics beaten by the most recently finished game (empty until a win).
    private(set) var lastImprovement: BestScoreRecord.Improvement = []
    private(set) var history: [ScoreRecord] = []

    /// Starting layout of the current game, used by `restart()`.
    private(set) var initialBoard: Board

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let store: ScoreStore
    @ObservationIgnored private let now: () -> Date

    var board: Board { state.board }
    var moves: Int { state.moveCount }
    var elapsed: TimeInterval { state.elapsedSeconds }
    var isWon: Bool { state.isWon }

    init(board: Board = .shuffled(), store: ScoreStore = ScoreStore(), now: @escaping () -> Date = Date.init) {
        self.state = GameState(board: board)
        self.initialBoard = board
        self.store = store
        self.now = now
        refreshScores()
    }

    func newGame() {
        stopTimer()
        lastImprovement = []
        state = .newGame(dimension: state.board.dimension)
        initialBoard = state.board
    }

    /// Replays the current puzzle from its starting layout, resetting moves and time.
    func restart() {
        stopTimer()
        lastImprovement = []
        state = GameState(board: initialBoard)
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
        lastImprovement = store.record(ScoreRecord(moves: state.moveCount, elapsedSeconds: state.elapsedSeconds,
                                 dimension: state.board.dimension, completedAt: now()))
        refreshScores()
    }

    private func refreshScores() {
        history = store.history(dimension: state.board.dimension)
        bestScore = store.best(dimension: state.board.dimension)
        bestRecord = store.bestRecord(dimension: state.board.dimension)
    }

    /// Refreshes elapsed time from the clock. Driven by the run-loop timer; exposed for tests.
    func tick() {
        state.tick(now: now())
    }

    /// Whether the on-screen stopwatch is currently ticking.
    var isTimerRunning: Bool { timer != nil }

    private func startTimer() {
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
