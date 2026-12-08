import Foundation

/// State of the game clock.
enum TimerState: Equatable, Sendable {
    /// No move made yet in the current game.
    case idle
    /// Clock running since the given date.
    case running(since: Date)
    /// Clock halted (game won).
    case stopped
}

/// Pure value model of a single game: board, metrics, timer and win status.
struct GameState: Equatable, Sendable {
    private(set) var board: Board
    private(set) var moveCount = 0
    private(set) var elapsedSeconds: TimeInterval = 0
    private(set) var timerState: TimerState = .idle
    private(set) var isWon = false

    /// Tile array (row-major, `0` is the empty cell).
    var tiles: [Int] { board.tiles }

    var isTimerRunning: Bool {
        if case .running = timerState { return true }
        return false
    }

    init(board: Board) {
        self.board = board
    }

    /// A fresh game on a newly generated solvable board.
    static func newGame(dimension: Int = Board.defaultDimension) -> GameState {
        GameState(board: PuzzleGenerator.generate(dimension: dimension))
    }

    static func newGame<G: RandomNumberGenerator>(dimension: Int = Board.defaultDimension,
                                                  using generator: inout G) -> GameState {
        GameState(board: PuzzleGenerator.generate(dimension: dimension, using: &generator))
    }

    /// Slides the tile at `index`. Returns `true` if a legal move was applied.
    @discardableResult
    mutating func moveTile(at index: Int, now: Date) -> Bool {
        apply(now: now) { $0.moveTile(at: index) }
    }

    /// Slides a tile in `direction`. Returns `true` if a legal move was applied.
    @discardableResult
    mutating func move(_ direction: MoveDirection, now: Date) -> Bool {
        apply(now: now) { $0.move(direction) }
    }

    /// Refreshes `elapsedSeconds` from the running clock.
    mutating func tick(now: Date) {
        if case .running(let since) = timerState {
            elapsedSeconds = max(0, now.timeIntervalSince(since))
        }
    }

    private mutating func apply(now: Date, _ change: (inout Board) -> Bool) -> Bool {
        guard !isWon else { return false }
        var next = board
        guard change(&next) else { return false }
        if timerState == .idle { timerState = .running(since: now) }
        board = next
        moveCount += 1
        tick(now: now)
        if board.isSolved {
            isWon = true
            timerState = .stopped
        }
        return true
    }
}
