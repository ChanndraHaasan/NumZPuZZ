import XCTest
@testable import NumZPuZZ

/// Deterministic generator for reproducible tests (SplitMix64).
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class PuzzleGeneratorTests: XCTestCase {
    func testGeneratedBoardsAreValidSolvableAndUnsolved() {
        var rng = SeededGenerator(state: 42)
        for _ in 0..<300 {
            let board = PuzzleGenerator.generate(using: &rng)
            XCTAssertEqual(board.tiles.count, 9)
            XCTAssertEqual(Set(board.tiles), Set(0...8))
            XCTAssertTrue(board.isSolvable)
            XCTAssertFalse(board.isSolved)
        }
    }

    func testSlideCountNeverBelowMinimum() {
        XCTAssertGreaterThanOrEqual(PuzzleGenerator.minimumSlides, 1_000)
        var a = SeededGenerator(state: 7)
        var b = SeededGenerator(state: 7)
        // Requesting fewer slides is clamped to the minimum, so output matches the default.
        XCTAssertEqual(PuzzleGenerator.generate(slides: 5, using: &a), PuzzleGenerator.generate(using: &b))
    }

    func testGeneratorProducesVariety() {
        var rng = SeededGenerator(state: 1)
        let boards = Set((0..<50).map { _ in PuzzleGenerator.generate(using: &rng) })
        XCTAssertGreaterThan(boards.count, 40)
    }
}

final class GameStateTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 1_000)

    func testNewGameStartsClean() {
        let state = GameState.newGame()
        XCTAssertEqual(state.moveCount, 0)
        XCTAssertEqual(state.elapsedSeconds, 0)
        XCTAssertEqual(state.timerState, .idle)
        XCTAssertFalse(state.isWon)
        XCTAssertTrue(state.board.isSolvable)
        XCTAssertFalse(state.board.isSolved)
    }

    func testFirstMoveStartsTimerAndCountsMoves() {
        var state = GameState(board: Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 7, 0, 8])!)
        XCTAssertFalse(state.moveTile(at: 0, now: t0))
        XCTAssertEqual(state.moveCount, 0)
        XCTAssertEqual(state.timerState, .idle)

        XCTAssertTrue(state.move(.right, now: t0))
        XCTAssertEqual(state.moveCount, 1)
        XCTAssertEqual(state.timerState, .running(since: t0))
        state.tick(now: t0.addingTimeInterval(12))
        XCTAssertEqual(state.elapsedSeconds, 12)
    }

    func testWinningStopsTimerAndLocksBoard() {
        var state = GameState(board: Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8])!)
        XCTAssertTrue(state.moveTile(at: 7, now: t0))
        XCTAssertTrue(state.moveTile(at: 8, now: t0.addingTimeInterval(3)))
        XCTAssertTrue(state.isWon)
        XCTAssertEqual(state.tiles, [1, 2, 3, 4, 5, 6, 7, 8, 0])
        XCTAssertEqual(state.moveCount, 2)
        XCTAssertEqual(state.elapsedSeconds, 3)
        XCTAssertEqual(state.timerState, .stopped)
        state.tick(now: t0.addingTimeInterval(100))
        XCTAssertEqual(state.elapsedSeconds, 3)
        XCTAssertFalse(state.move(.right, now: t0))
    }

    @MainActor
    func testViewModelNewGameResetsMetrics() {
        let suite = "NumZPuZZTests.GameViewModel"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = t0
        let vm = GameViewModel(board: Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 7, 0, 8])!,
                               store: ScoreStore(defaults: defaults), now: { start })
        vm.move(.right)
        XCTAssertEqual(vm.moves, 1)
        XCTAssertTrue(vm.state.isTimerRunning)
        vm.newGame()
        XCTAssertEqual(vm.moves, 0)
        XCTAssertEqual(vm.elapsed, 0)
        XCTAssertEqual(vm.state.timerState, .idle)
        XCTAssertFalse(vm.isWon)
        XCTAssertFalse(vm.board.isSolved)
    }
}
