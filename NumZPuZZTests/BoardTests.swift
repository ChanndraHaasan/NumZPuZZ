import XCTest
@testable import NumZPuZZ

final class BoardTests: XCTestCase {
    func testSolvedBoardLayout() {
        let board = Board.solved()
        XCTAssertEqual(board.tiles, [1, 2, 3, 4, 5, 6, 7, 8, 0])
        XCTAssertTrue(board.isSolved)
        XCTAssertTrue(board.isSolvable)
    }

    func testInvalidTilesRejected() {
        XCTAssertNil(Board(dimension: 3, tiles: [1, 1, 2, 3, 4, 5, 6, 7, 0]))
        XCTAssertNil(Board(dimension: 3, tiles: [1, 2, 3]))
    }

    func testOnlyAdjacentTilesMove() {
        var board = Board.solved()
        XCTAssertFalse(board.moveTile(at: 0))
        XCTAssertTrue(board.moveTile(at: 7))
        XCTAssertEqual(board.tiles, [1, 2, 3, 4, 5, 6, 7, 0, 8])
    }

    func testDirectionalMoves() {
        var board = Board.solved()
        XCTAssertFalse(board.move(.up))
        XCTAssertFalse(board.move(.left))
        XCTAssertTrue(board.move(.right))
        XCTAssertEqual(board.emptyIndex, 7)
        XCTAssertTrue(board.move(.down))
        XCTAssertEqual(board.emptyIndex, 4)
    }

    func testUnsolvableDetected() {
        let board = Board(dimension: 3, tiles: [2, 1, 3, 4, 5, 6, 7, 8, 0])!
        XCTAssertFalse(board.isSolvable)
    }

    func testShuffledBoardsAreSolvableAndUnsolved() {
        for _ in 0..<200 {
            let board = Board.shuffled()
            XCTAssertTrue(board.isSolvable)
            XCTAssertFalse(board.isSolved)
        }
    }
}

final class ScoreStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "NumZPuZZTests.ScoreStore"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testHistoryAndBest() {
        let store = ScoreStore(defaults: defaults)
        XCTAssertNil(store.best())
        store.record(ScoreRecord(moves: 30, elapsedSeconds: 40))
        store.record(ScoreRecord(moves: 22, elapsedSeconds: 90))
        store.record(ScoreRecord(moves: 22, elapsedSeconds: 50))
        XCTAssertEqual(store.history().count, 3)
        XCTAssertEqual(store.best()?.moves, 22)
        XCTAssertEqual(store.best()?.elapsedSeconds, 50)
    }

    func testTimeFormatting() {
        XCTAssertEqual(TimeFormatter.string(from: 5), "00:05")
        XCTAssertEqual(TimeFormatter.string(from: 0), "00:00")
        XCTAssertEqual(TimeFormatter.string(from: 125), "02:05")
        XCTAssertEqual(TimeFormatter.string(from: 3725), "1:02:05")
    }
}
