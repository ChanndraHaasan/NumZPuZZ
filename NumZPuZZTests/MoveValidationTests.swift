import SwiftUI
import XCTest
@testable import NumZPuZZ

final class MoveValidationTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 1_000)

    /// Empty cell in the centre:
    /// 1 2 3
    /// 4 0 5
    /// 6 7 8
    private var centreEmpty: Board { Board(dimension: 3, tiles: [1, 2, 3, 4, 0, 5, 6, 7, 8])! }

    func testOnlyOrthogonalNeighboursAreMovable() {
        let board = centreEmpty
        let movable = Set(board.tiles.indices.filter { board.canMove(tileAt: $0) })
        XCTAssertEqual(movable, [1, 3, 5, 7])
    }

    func testDiagonalAndDistantTilesRejected() {
        var board = centreEmpty
        for index in [0, 2, 6, 8, 4, -1, 9] {
            XCTAssertFalse(board.moveTile(at: index), "index \(index) should be illegal")
        }
        XCTAssertEqual(board, centreEmpty)

        // Corner empty: tiles two cells away in the same row/column are not adjacent.
        var corner = Board.solved()
        XCTAssertFalse(corner.moveTile(at: 6))
        XCTAssertFalse(corner.moveTile(at: 2))
        XCTAssertFalse(corner.moveTile(at: 4))
        XCTAssertEqual(corner, .solved())
    }

    func testEveryArrowDirectionSlidesCorrectTile() {
        let expected: [(MoveDirection, Int)] = [(.up, 7), (.down, 2), (.left, 5), (.right, 4)]
        for (direction, tile) in expected {
            var board = centreEmpty
            XCTAssertTrue(board.move(direction))
            XCTAssertEqual(board.tiles[4], tile, "\(direction)")
            XCTAssertEqual(board.tiles.filter { $0 == 0 }.count, 1)
        }
    }

    func testArrowsAtEdgeAreNoOps() {
        var board = Board.solved() // empty bottom-right
        XCTAssertFalse(board.move(.up))
        XCTAssertFalse(board.move(.left))
        XCTAssertEqual(board, .solved())
    }

    func testArrowKeyMapping() {
        XCTAssertEqual(MoveDirection(arrowKey: .upArrow), .up)
        XCTAssertEqual(MoveDirection(arrowKey: .downArrow), .down)
        XCTAssertEqual(MoveDirection(arrowKey: .leftArrow), .left)
        XCTAssertEqual(MoveDirection(arrowKey: .rightArrow), .right)
        XCTAssertNil(MoveDirection(arrowKey: .space))
        XCTAssertNil(MoveDirection(arrowKey: "a"))
    }

    func testMoveCountIncrementsByOnePerValidMoveOnly() {
        var state = GameState(board: centreEmpty)
        XCTAssertTrue(state.moveTile(at: 1, now: t0))
        XCTAssertEqual(state.moveCount, 1)
        XCTAssertFalse(state.moveTile(at: 8, now: t0))
        XCTAssertFalse(state.move(.down, now: t0)) // empty now on top row
        XCTAssertEqual(state.moveCount, 1)
        XCTAssertTrue(state.move(.up, now: t0))
        XCTAssertEqual(state.moveCount, 2)
    }

    func testInvalidAttemptLeavesStateUntouched() {
        var state = GameState(board: centreEmpty)
        let before = state
        XCTAssertFalse(state.moveTile(at: 0, now: t0))
        XCTAssertEqual(state, before)
        XCTAssertEqual(state.timerState, .idle)
    }

    @MainActor
    func testViewModelClickAndKeyboardMoves() {
        let suite = "NumZPuZZTests.MoveValidation"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = t0
        let vm = GameViewModel(board: centreEmpty, store: ScoreStore(defaults: defaults), now: { start })

        XCTAssertFalse(vm.tapTile(at: 0))
        XCTAssertEqual(vm.moves, 0)
        XCTAssertEqual(vm.board, centreEmpty)

        XCTAssertTrue(vm.tapTile(at: 5))
        XCTAssertEqual(vm.moves, 1)
        XCTAssertEqual(vm.board.emptyIndex, 5)

        XCTAssertFalse(vm.move(.left)) // nothing to the right of the empty cell
        XCTAssertEqual(vm.moves, 1)

        XCTAssertTrue(vm.move(.right))
        XCTAssertEqual(vm.moves, 2)
        XCTAssertEqual(vm.board.emptyIndex, 4)
    }
}
