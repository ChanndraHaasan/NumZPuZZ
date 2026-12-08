import XCTest
@testable import NumZPuZZ

@MainActor
final class GameControlTests: XCTestCase {
    private func makeViewModel() throws -> (GameViewModel, Board) {
        let start = try XCTUnwrap(Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8]))
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "Control.\(UUID().uuidString)"))
        return (GameViewModel(board: start, store: ScoreStore(defaults: defaults)), start)
    }

    func testRestartRestoresInitialBoardAndResetsStats() throws {
        let (vm, start) = try makeViewModel()
        XCTAssertTrue(vm.tapTile(at: 7))
        XCTAssertEqual(vm.moves, 1)
        XCTAssertTrue(vm.isTimerRunning)
        vm.restart()
        XCTAssertEqual(vm.board, start)
        XCTAssertEqual(vm.moves, 0)
        XCTAssertEqual(vm.elapsed, 0)
        XCTAssertFalse(vm.isTimerRunning)
    }

    func testNewGameResetsStatsAndUpdatesRestartTarget() throws {
        let (vm, _) = try makeViewModel()
        vm.tapTile(at: 7)
        vm.newGame()
        XCTAssertEqual(vm.moves, 0)
        XCTAssertFalse(vm.isWon)
        XCTAssertEqual(vm.initialBoard, vm.board)
        vm.restart()
        XCTAssertEqual(vm.board, vm.initialBoard)
        XCTAssertEqual(vm.moves, 0)
    }
}
