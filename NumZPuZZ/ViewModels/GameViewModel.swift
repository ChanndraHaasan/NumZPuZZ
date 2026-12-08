import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {
    private(set) var board: Board
    private(set) var moves = 0
    private(set) var elapsed: TimeInterval = 0
    private(set) var isWon = false
    private(set) var bestScore: ScoreRecord?
    private(set) var history: [ScoreRecord] = []

    @ObservationIgnored private var startDate: Date?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let store: ScoreStore
    @ObservationIgnored private let now: () -> Date

    init(board: Board = .shuffled(), store: ScoreStore = ScoreStore(), now: @escaping () -> Date = Date.init) {
        self.board = board
        self.store = store
        self.now = now
        refreshScores()
    }

    func newGame() {
        stopTimer()
        board = .shuffled(dimension: board.dimension)
        moves = 0
        elapsed = 0
        isWon = false
        startDate = nil
    }

    func tapTile(at index: Int) {
        guard !isWon else { return }
        var next = board
        if next.moveTile(at: index) { apply(next) }
    }

    func move(_ direction: MoveDirection) {
        guard !isWon else { return }
        var next = board
        if next.move(direction) { apply(next) }
    }

    private func apply(_ next: Board) {
        if startDate == nil { startTimer() }
        board = next
        moves += 1
        if board.isSolved { finish() }
    }

    private func finish() {
        updateElapsed()
        stopTimer()
        isWon = true
        store.record(ScoreRecord(moves: moves, elapsedSeconds: elapsed, dimension: board.dimension, completedAt: now()))
        refreshScores()
    }

    private func refreshScores() {
        history = store.history(dimension: board.dimension)
        bestScore = store.best(dimension: board.dimension)
    }

    private func startTimer() {
        startDate = now()
        let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.updateElapsed() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func updateElapsed() {
        if let startDate { elapsed = now().timeIntervalSince(startDate) }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
