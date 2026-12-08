import XCTest
@testable import NumZPuZZ

/// Mutable clock injected into the view model so timing is deterministic.
private final class TestClock: @unchecked Sendable {
    var date = Date(timeIntervalSinceReferenceDate: 1_000)
    func advance(_ seconds: TimeInterval) { date = date.addingTimeInterval(seconds) }
}

final class BestScoreRecordTests: XCTestCase {
    func testMergeTracksMetricsIndependently() {
        var best = BestScoreRecord(first: ScoreRecord(moves: 30, elapsedSeconds: 60))
        XCTAssertEqual(best.merge(ScoreRecord(moves: 25, elapsedSeconds: 90)), .moves)
        XCTAssertEqual(best.merge(ScoreRecord(moves: 40, elapsedSeconds: 45)), .time)
        XCTAssertEqual(best.merge(ScoreRecord(moves: 25, elapsedSeconds: 45)), [])
        XCTAssertEqual(best.merge(ScoreRecord(moves: 20, elapsedSeconds: 30)), [.moves, .time])
        XCTAssertEqual(best.minMoves, 20)
        XCTAssertEqual(best.fastestSeconds, 30)
    }
}

final class ScoreStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ScoreStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    func testEmptyStoreHasNoBest() {
        XCTAssertNil(ScoreStore(defaults: defaults).bestRecord())
    }

    func testBestsPersistAcrossStoreInstances() {
        let store = ScoreStore(defaults: defaults)
        XCTAssertEqual(store.record(ScoreRecord(moves: 30, elapsedSeconds: 60)), [.moves, .time])
        XCTAssertEqual(store.record(ScoreRecord(moves: 22, elapsedSeconds: 80)), .moves)
        XCTAssertEqual(store.record(ScoreRecord(moves: 50, elapsedSeconds: 41)), .time)

        let reloaded = ScoreStore(defaults: defaults)
        let best = try? XCTUnwrap(reloaded.bestRecord())
        XCTAssertEqual(best?.minMoves, 22)
        XCTAssertEqual(best?.fastestSeconds, 41)
        XCTAssertEqual(reloaded.history().count, 3)
    }

    func testBestDerivedFromLegacyHistoryWhenRecordMissing() throws {
        let legacy = [ScoreRecord(moves: 40, elapsedSeconds: 20), ScoreRecord(moves: 18, elapsedSeconds: 99)]
        defaults.set(try JSONEncoder().encode(legacy), forKey: ScoreStore.historyKey)
        let best = try XCTUnwrap(ScoreStore(defaults: defaults).bestRecord())
        XCTAssertEqual(best.minMoves, 18)
        XCTAssertEqual(best.fastestSeconds, 20)
    }

    func testBestsAreSeparatedByDimension() {
        let store = ScoreStore(defaults: defaults)
        store.record(ScoreRecord(moves: 10, elapsedSeconds: 5, dimension: 3))
        XCTAssertNil(store.bestRecord(dimension: 4))
        XCTAssertEqual(store.bestRecord(dimension: 3)?.minMoves, 10)
    }

    func testHistoryIsCapped() {
        let store = ScoreStore(defaults: defaults)
        for i in 0..<(ScoreStore.maxHistory + 5) {
            store.record(ScoreRecord(moves: 100 + i, elapsedSeconds: 10,
                                     completedAt: Date(timeIntervalSinceReferenceDate: Double(i))))
        }
        XCTAssertEqual(store.history().count, ScoreStore.maxHistory)
        XCTAssertEqual(store.bestRecord()?.minMoves, 100)
    }
}

@MainActor
final class TimerAndScoreViewModelTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        suiteName = "TimerTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    /// Two moves from solved: tap index 7, then index 8.
    private func twoMoveBoard() throws -> Board {
        try XCTUnwrap(Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8]))
    }

    private func makeViewModel(clock: TestClock) throws -> GameViewModel {
        GameViewModel(board: try twoMoveBoard(), store: ScoreStore(defaults: defaults), now: { clock.date })
    }

    func testTimerIdleUntilFirstValidMove() throws {
        let clock = TestClock()
        let vm = try makeViewModel(clock: clock)
        XCTAssertFalse(vm.tapTile(at: 0), "Non-adjacent tile must not move")
        clock.advance(10)
        vm.tick()
        XCTAssertFalse(vm.isTimerRunning)
        XCTAssertEqual(vm.elapsed, 0)

        XCTAssertTrue(vm.tapTile(at: 7))
        XCTAssertTrue(vm.isTimerRunning)
        clock.advance(3)
        vm.tick()
        XCTAssertEqual(vm.elapsed, 3, accuracy: 0.001)
    }

    func testTimerStopsOnWinAndElapsedFreezes() throws {
        let clock = TestClock()
        let vm = try makeViewModel(clock: clock)
        vm.tapTile(at: 7)
        clock.advance(5)
        vm.tapTile(at: 8)
        XCTAssertTrue(vm.isWon)
        XCTAssertFalse(vm.isTimerRunning)
        XCTAssertEqual(vm.elapsed, 5, accuracy: 0.001)
        clock.advance(30)
        vm.tick()
        XCTAssertEqual(vm.elapsed, 5, accuracy: 0.001)
    }

    func testWinUpdatesBestInstantlyAndPersists() throws {
        let store = ScoreStore(defaults: defaults)
        store.record(ScoreRecord(moves: 9, elapsedSeconds: 2))

        let clock = TestClock()
        let vm = try makeViewModel(clock: clock)
        XCTAssertEqual(vm.bestRecord?.minMoves, 9)
        vm.tapTile(at: 7)
        clock.advance(4)
        vm.tapTile(at: 8)

        XCTAssertEqual(vm.lastImprovement, .moves)
        XCTAssertEqual(vm.bestRecord?.minMoves, 2)
        XCTAssertEqual(vm.bestRecord?.fastestSeconds, 2)
        XCTAssertEqual(ScoreStore(defaults: defaults).bestRecord()?.minMoves, 2)

        vm.newGame()
        XCTAssertEqual(vm.lastImprovement, [])
        XCTAssertFalse(vm.isTimerRunning)
        XCTAssertEqual(vm.elapsed, 0)
    }
}
