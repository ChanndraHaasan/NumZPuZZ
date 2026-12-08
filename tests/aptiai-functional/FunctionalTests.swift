import Foundation

// Minimal functional test harness: each check records pass/fail with its requirement tag.
struct CheckResult: Codable { let name: String; let requirement: String; let passed: Bool; let detail: String }
nonisolated(unsafe) var results: [CheckResult] = []

func check(_ name: String, _ req: String, _ cond: @autoclosure () -> Bool, _ detail: @autoclosure () -> String = "") {
    let ok = cond()
    results.append(CheckResult(name: name, requirement: req, passed: ok, detail: ok ? "" : detail()))
    print("\(ok ? "PASS" : "FAIL") [\(req)] \(name)\(ok ? "" : " -- " + detail())")
}

final class Clock {
    var t = Date(timeIntervalSince1970: 1_000_000)
    func advance(_ s: Double) { t = t.addingTimeInterval(s) }
}

func freshDefaults() -> UserDefaults {
    let name = "aptiai.functional.\(UUID().uuidString)"
    let d = UserDefaults(suiteName: name)!
    d.removePersistentDomain(forName: name)
    return d
}

let oneAway = Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 7, 0, 8])!  // .left solves it
let twoAway = Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8])!  // .left, .left solves it
let centre = Board(dimension: 3, tiles: [1, 2, 3, 4, 0, 5, 6, 7, 8])!   // empty at index 4
let solvedTiles = [1, 2, 3, 4, 5, 6, 7, 8, 0]

@main @MainActor struct FunctionalTests {
    static func main() {
        moduleGeneration()
        moduleMovement()
        moduleTimer()
        moduleWinAndScores()
        nonFunctional()
        let failed = results.filter { !$0.passed }.count
        print("\nTOTAL \(results.count) PASSED \(results.count - failed) FAILED \(failed)")
        if let data = try? JSONEncoder().encode(results) {
            try? data.write(to: URL(fileURLWithPath: "tests/aptiai-functional/build/results.json"))
        }
        exit(failed == 0 ? 0 : 1)
    }

    // MARK: Module 1
    static func moduleGeneration() {
        var allValid = true, allSolvable = true, noneSolved = true
        var distinct = Set<[Int]>()
        for _ in 0..<500 {
            let b = PuzzleGenerator.generate()
            if b.dimension != 3 || b.tiles.count != 9 || Set(b.tiles) != Set(0...8) { allValid = false }
            if !b.isSolvable { allSolvable = false }
            if b.isSolved { noneSolved = false }
            distinct.insert(b.tiles)
        }
        check("Generated boards are 3x3 with tiles 1-8 and one empty cell (500 samples)", "FR-1", allValid)
        check("Generated boards are all solvable by inversion parity (500 samples)", "FR-2", allSolvable)
        check("Generated boards are never already solved", "FR-2", noneSolved)
        check("Generated boards are randomised (>100 distinct of 500)", "FR-2", distinct.count > 100, "distinct=\(distinct.count)")
        check("Generator minimum is at least 1,000 slides", "FR-2", PuzzleGenerator.minimumSlides >= 1000)

        var r1 = SeededRNG(seed: 42), r2 = SeededRNG(seed: 42)
        let a = PuzzleGenerator.generate(slides: 1, using: &r1)
        let b = PuzzleGenerator.generate(slides: 1000, using: &r2)
        check("Requested slide counts below 1,000 are clamped up to 1,000", "FR-2", a == b)

        let reachable = bfsReachable()
        var rng = SystemRandomNumberGenerator()
        var allReach = true
        for _ in 0..<200 where !reachable.contains(Board.shuffled(using: &rng).tiles) { allReach = false }
        check("Generated boards reachable from solved state (BFS proof over 181,440 states)", "FR-2",
              allReach && reachable.count == 181_440, "reachable=\(reachable.count)")
        let unsolvable = Board(dimension: 3, tiles: [2, 1, 3, 4, 5, 6, 7, 8, 0])!
        check("Parity check rejects a known unsolvable layout", "FR-2", !unsolvable.isSolvable && !reachable.contains(unsolvable.tiles))
        check("Invalid tile arrays are rejected by the model", "FR-1",
              Board(dimension: 3, tiles: [1, 1, 3, 4, 5, 6, 7, 8, 0]) == nil && Board(dimension: 3, tiles: [1, 2, 3]) == nil)

        let vm = GameViewModel(store: ScoreStore(defaults: freshDefaults()))
        check("Launch: 0 moves, 0 elapsed, timer idle, not won", "FR-1/FR-3",
              vm.moves == 0 && vm.elapsed == 0 && !vm.isTimerRunning && vm.state.timerState == .idle && !vm.isWon)
        check("Launch: initial board valid, solvable, unsolved", "FR-1",
              Set(vm.board.tiles) == Set(0...8) && vm.board.isSolvable && !vm.board.isSolved)
        check("Launch with no saved scores: best record is nil (shown as --)", "FR-11", vm.bestRecord == nil && vm.bestScore == nil)

        let clock = Clock()
        let vm2 = GameViewModel(board: twoAway, store: ScoreStore(defaults: freshDefaults()), now: { clock.t })
        vm2.move(.left); clock.advance(5); vm2.tick()
        let before = vm2.board
        vm2.newGame()
        check("New Game resets move counter to 0", "FR-3", vm2.moves == 0)
        check("New Game stops and resets timer", "FR-3", vm2.elapsed == 0 && !vm2.isTimerRunning && vm2.state.timerState == .idle)
        check("New Game produces a fresh valid, solvable, unsolved board", "FR-1",
              vm2.board != before && vm2.board.isSolvable && !vm2.board.isSolved)
        let start = vm2.board
        _ = (0..<9).first { vm2.tapTile(at: $0) }
        clock.advance(4); vm2.tick()
        vm2.restart()
        check("Restart returns to same starting layout, 0 moves, idle timer", "Screen 1",
              vm2.board == start && vm2.moves == 0 && vm2.elapsed == 0 && vm2.state.timerState == .idle)
    }

    // MARK: Module 2
    static func moduleMovement() {
        check("Orthogonal neighbours of empty cell are movable", "FR-4", [1, 3, 5, 7].allSatisfy { centre.canMove(tileAt: $0) })
        check("Diagonal neighbours of empty cell are NOT movable", "FR-4", [0, 2, 6, 8].allSatisfy { !centre.canMove(tileAt: $0) })
        let corner = Board.solved()
        check("Tiles two cells away in same row/column are not movable", "FR-4", !corner.canMove(tileAt: 6) && !corner.canMove(tileAt: 2))
        check("Empty cell and out-of-range indices are not movable", "FR-4/FR-7",
              !corner.canMove(tileAt: 8) && !corner.canMove(tileAt: -1) && !corner.canMove(tileAt: 9) && !corner.canMove(tileAt: 100))
        let wrap = Board(dimension: 3, tiles: [1, 2, 0, 3, 4, 5, 6, 7, 8])!
        check("No row wrap-around (index 3 is not adjacent to index 2)", "FR-4", !wrap.canMove(tileAt: 3))

        let clock = Clock()
        let vm = GameViewModel(board: centre, store: ScoreStore(defaults: freshDefaults()), now: { clock.t })
        let ok = vm.tapTile(at: 1)
        check("Click on adjacent tile slides it into the empty cell", "FR-5", ok && vm.board.tiles == [1, 0, 3, 4, 2, 5, 6, 7, 8])
        check("Valid click increments move count by exactly 1", "FR-8", vm.moves == 1)
        let snap = vm.board
        let bad = [0, 2, 1, 8, -1, 9].map { vm.tapTile(at: $0) }
        check("Invalid clicks (diagonal/non-adjacent/empty/out of range) change nothing", "FR-7",
              bad.allSatisfy { !$0 } && vm.board == snap && vm.moves == 1, "results=\(bad) moves=\(vm.moves)")

        func after(_ d: MoveDirection) -> [Int] { var b = centre; b.move(d); return b.tiles }
        check("Down arrow moves the tile ABOVE the empty cell down", "FR-6", after(.down) == [1, 0, 3, 4, 2, 5, 6, 7, 8])
        check("Up arrow moves the tile BELOW the empty cell up", "FR-6", after(.up) == [1, 2, 3, 4, 7, 5, 6, 0, 8])
        check("Right arrow moves the tile LEFT of the empty cell right", "FR-6", after(.right) == [1, 2, 3, 0, 4, 5, 6, 7, 8])
        check("Left arrow moves the tile RIGHT of the empty cell left", "FR-6", after(.left) == [1, 2, 3, 4, 5, 0, 6, 7, 8])

        let vm2 = GameViewModel(board: Board(dimension: 3, tiles: [1, 2, 3, 4, 5, 6, 8, 7, 0])!,
                                store: ScoreStore(defaults: freshDefaults()), now: { clock.t })
        let s = vm2.board
        let u = vm2.move(.up), l = vm2.move(.left)
        check("Arrow keys with no tile in that vector are ignored (no change/count/timer)", "FR-7",
              !u && !l && vm2.board == s && vm2.moves == 0 && vm2.state.timerState == .idle)
        let d = vm2.move(.down), r = vm2.move(.right)
        check("Valid arrow keys move and each increments counter by 1", "FR-6/FR-8", d && r && vm2.moves == 2)
        check("Arrow keys map to directions; other keys ignored", "FR-6",
              MoveDirection(arrowKey: .upArrow) == .up && MoveDirection(arrowKey: .downArrow) == .down
              && MoveDirection(arrowKey: .leftArrow) == .left && MoveDirection(arrowKey: .rightArrow) == .right
              && MoveDirection(arrowKey: .space) == nil)

        let vm3 = GameViewModel(store: ScoreStore(defaults: freshDefaults()))
        var succ = 0, valid = true
        for _ in 0..<2000 where !vm3.isWon {
            let moved = Bool.random() ? vm3.tapTile(at: Int.random(in: -1...9)) : vm3.move(MoveDirection.allCases.randomElement()!)
            if moved { succ += 1 }
            if Set(vm3.board.tiles) != Set(0...8) || !vm3.board.isSolvable { valid = false }
        }
        check("2,000 random mixed inputs: counter == successful moves, board stays valid/solvable", "FR-8/FR-4",
              valid && vm3.moves == succ, "moves=\(vm3.moves) succ=\(succ)")
    }

    // MARK: Module 3
    static func moduleTimer() {
        let clock = Clock()
        let vm = GameViewModel(board: centre, store: ScoreStore(defaults: freshDefaults()), now: { clock.t })
        clock.advance(10); vm.tick()
        check("Timer stays idle at 0 before the first move", "FR-9", vm.elapsed == 0 && !vm.isTimerRunning)
        vm.tapTile(at: 0)
        check("Invalid first input does not start the timer", "FR-9", !vm.isTimerRunning && vm.state.timerState == .idle)
        vm.tapTile(at: 1)
        check("Timer starts on first valid move", "FR-9", vm.isTimerRunning && vm.state.isTimerRunning)
        clock.advance(3.4); vm.tick()
        check("Elapsed measured from first move (3.4s -> 3 whole seconds)", "FR-9", Int(vm.elapsed) == 3, "elapsed=\(vm.elapsed)")
        check("Time formatter shows mm:ss (00:00, 01:05, 1:02:05)", "FR-9",
              TimeFormatter.string(from: 0) == "00:00" && TimeFormatter.string(from: 65.9) == "01:05"
              && TimeFormatter.string(from: 3725) == "1:02:05")
        vm.newGame()

        let real = GameViewModel(board: twoAway, store: ScoreStore(defaults: freshDefaults()))
        real.move(.left)
        RunLoop.main.run(until: Date().addingTimeInterval(1.3))
        check("Real stopwatch advances while running (~1.3s wall clock)", "FR-9",
              real.elapsed >= 1.0 && real.elapsed < 2.0, "elapsed=\(real.elapsed)")
        real.move(.left)
        let atWin = real.elapsed
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        check("Timer pauses on win (elapsed frozen afterwards)", "FR-10",
              real.isWon && !real.isTimerRunning && real.elapsed == atWin && real.state.timerState == .stopped)
    }

    // MARK: Module 4
    static func moduleWinAndScores() {
        let defaults = freshDefaults(); let clock = Clock()
        let vm = GameViewModel(board: twoAway, store: ScoreStore(defaults: defaults), now: { clock.t })
        vm.move(.left)
        check("Not won after a non-solving move", "FR-12", !vm.isWon)
        clock.advance(7); vm.move(.left)
        check("Win detected exactly when tiles are [1..8, empty]", "FR-12", vm.isWon && vm.board.tiles == solvedTiles)
        check("Final stats for overlay are accurate: 2 moves, 7 s", "FR-13",
              vm.moves == 2 && Int(vm.elapsed) == 7, "moves=\(vm.moves) elapsed=\(vm.elapsed)")
        let snap = vm.board
        let post = [vm.move(.right), vm.tapTile(at: 7)]
        check("Moves after win are ignored (board locked, counter frozen)", "FR-10/FR-12",
              post.allSatisfy { !$0 } && vm.board == snap && vm.moves == 2)
        check("First win stores a best score", "FR-11/FR-14", vm.bestRecord?.minMoves == 2 && vm.bestRecord?.fastestSeconds == 7)
        let relaunched = GameViewModel(store: ScoreStore(defaults: defaults))
        check("Best score persists across relaunch (new VM, same UserDefaults)", "FR-11",
              relaunched.bestRecord?.minMoves == 2 && relaunched.bestScore?.moves == 2)
        vm.newGame()
        check("Play Again clears win state and starts a fresh puzzle", "FR-13",
              !vm.isWon && vm.moves == 0 && vm.elapsed == 0 && !vm.board.isSolved)

        let vm2 = GameViewModel(board: oneAway, store: ScoreStore(defaults: defaults), now: { clock.t })
        vm2.move(.right); clock.advance(20); vm2.move(.left); vm2.move(.left)
        check("Setup: a 3-move / 20 s game is won", "FR-12", vm2.isWon && vm2.moves == 3)
        check("Worse result does not overwrite best moves/time", "FR-14",
              vm2.bestRecord?.minMoves == 2 && vm2.bestRecord?.fastestSeconds == 7 && vm2.lastImprovement.isEmpty,
              "best=\(String(describing: vm2.bestRecord))")
        let vm3 = GameViewModel(board: oneAway, store: ScoreStore(defaults: defaults), now: { clock.t })
        vm3.move(.left)
        check("Better result overwrites stored best instantly", "FR-14",
              vm3.bestRecord?.minMoves == 1 && vm3.bestRecord?.fastestSeconds == 0 && vm3.lastImprovement.contains(.moves))
        check("Overwritten best persists after relaunch", "FR-14", ScoreStore(defaults: defaults).bestRecord()?.minMoves == 1)

        let a = ScoreRecord(moves: 10, elapsedSeconds: 50), b = ScoreRecord(moves: 10, elapsedSeconds: 40)
        let c = ScoreRecord(moves: 9, elapsedSeconds: 99)
        check("Best ranking: fewer moves first, time breaks ties", "FR-11", b.isBetter(than: a) && c.isBetter(than: b) && !a.isBetter(than: b))
        let d = freshDefaults(); let s = ScoreStore(defaults: d)
        s.record(a); s.record(c); s.record(b)
        check("Store's single best is the fewest-moves game", "FR-11", s.best()?.moves == 9)
        d.set(Data("garbage".utf8), forKey: ScoreStore.historyKey)
        d.set(Data("x".utf8), forKey: ScoreStore.bestKey(dimension: 3))
        let corrupt = GameViewModel(store: s)
        check("Corrupted persisted data degrades gracefully to no best score (no crash)", "FR-11", corrupt.bestRecord == nil)
    }

    // MARK: NFR / static checks
    static func nonFunctional() {
        let ent = (try? String(contentsOfFile: "NumZPuZZ/NumZPuZZ.entitlements", encoding: .utf8)) ?? ""
        check("App Sandbox entitlement enabled", "NFR-2", ent.contains("com.apple.security.app-sandbox") && ent.contains("<true/>"))
        check("No network client entitlement", "NFR-3", !ent.contains("network.client"))
        let pbx = (try? String(contentsOfFile: "NumZPuZZ.xcodeproj/project.pbxproj", encoding: .utf8)) ?? ""
        check("Deployment target macOS 14.0", "NFR-5", pbx.contains("MACOSX_DEPLOYMENT_TARGET = 14.0"))
        let files = (FileManager.default.enumerator(atPath: "NumZPuZZ")?.allObjects as? [String] ?? []).filter { $0.hasSuffix(".swift") }
        let all = files.compactMap { try? String(contentsOfFile: "NumZPuZZ/" + $0, encoding: .utf8) }.joined()
        check("No networking APIs in app sources", "NFR-3", !all.isEmpty && !all.contains("URLSession") && !all.contains("URLRequest"))
        check("Board view enforces 1:1 aspect ratio", "NFR-6", all.contains(".aspectRatio(1, contentMode: .fit)"))
        check("Tiles and controls expose accessibility identifiers", "NFR-4",
              ["AccessibilityID.tile(", "AccessibilityID.newGameButton", "AccessibilityID.restartButton",
               "AccessibilityID.playAgainButton"].allSatisfy(all.contains))
        check("Overlay shows 'Puzzle Solved!' + 'Play Again'; header shows '--' with no best", "FR-13",
              all.contains("Puzzle Solved!") && all.contains("\"Play Again\"") && all.contains("\"--\""))
    }

    static func bfsReachable() -> Set<[Int]> {
        var seen: Set<[Int]> = [Board.solved().tiles]
        var queue = [Board.solved()]; var i = 0
        while i < queue.count {
            let b = queue[i]; i += 1
            for d in MoveDirection.allCases {
                var n = b
                if n.move(d), seen.insert(n.tiles).inserted { queue.append(n) }
            }
        }
        return seen
    }
}

struct SeededRNG: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
