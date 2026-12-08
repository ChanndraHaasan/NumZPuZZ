import Foundation
import SwiftUI
import AppKit

// Performance harness for NumZPuZZ. Compiled with -O together with the app sources (minus @main).
// NumZPuZZ is offline-only (no APIs), so "response time" = latency of user-facing operations,
// and "concurrent users" = parallel independent game sessions on separate threads.

struct PerfResult: Codable {
    let name: String; let requirement: String; let status: String
    let p50ms: Double?; let p95ms: Double?; let maxms: Double?; let budgetms: Double?; let detail: String
}
nonisolated(unsafe) var results: [PerfResult] = []

func now() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
func pct(_ xs: [Double], _ p: Double) -> Double {
    let s = xs.sorted(); return s[min(s.count - 1, Int(Double(s.count - 1) * p))]
}
func record(_ name: String, _ req: String, samplesMs xs: [Double], budgetP95 budget: Double, warnFactor: Double = 0.5, note: String = "") {
    let p50 = pct(xs, 0.5), p95 = pct(xs, 0.95), mx = xs.max()!
    let status = p95 > budget ? "fail" : (p95 > budget * warnFactor ? "warn" : "pass")
    let d = String(format: "n=%d p50=%.4fms p95=%.4fms max=%.4fms budget(p95)=%.1fms. %@", xs.count, p50, p95, mx, budget, note)
    results.append(PerfResult(name: name, requirement: req, status: status, p50ms: p50, p95ms: p95, maxms: mx, budgetms: budget, detail: d))
    print("\(status.uppercased()) [\(req)] \(name) -- \(d)")
}
func recordPlain(_ name: String, _ req: String, _ status: String, _ detail: String) {
    results.append(PerfResult(name: name, requirement: req, status: status, p50ms: nil, p95ms: nil, maxms: nil, budgetms: nil, detail: detail))
    print("\(status.uppercased()) [\(req)] \(name) -- \(detail)")
}
func time(_ body: () -> Void) -> Double { let t = now(); body(); return Double(now() - t) / 1e6 }

func freshDefaults() -> UserDefaults {
    let name = "aptiai.perf.\(UUID().uuidString)"
    let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name); return d
}

@main @MainActor struct PerfTests {
    static func main() {
        // 1. Board generation (New Game) — must feel instant: budget 16ms (one frame).
        var gen: [Double] = []
        for _ in 0..<2000 { gen.append(time { _ = Board.shuffled() }) }
        record("New Game board generation latency (1,000+ slide shuffle)", "FR-2/NFR-1", samplesMs: gen, budgetP95: 16)

        // 2. Single move validation + apply (model) — budget 1ms.
        var b = Board.shuffled(); var mv: [Double] = []
        let dirs = MoveDirection.allCases
        for i in 0..<100_000 { let d = dirs[i % 4]; mv.append(time { _ = b.move(d) }) }
        record("Board.move latency (model)", "FR-4/NFR-1", samplesMs: mv, budgetP95: 1)

        // 3. ViewModel tap/arrow handling incl. win check & timer bookkeeping — budget 2ms (well under 1 frame).
        let vm = GameViewModel(board: .shuffled(), store: ScoreStore(defaults: freshDefaults()))
        var vmLat: [Double] = []
        for i in 0..<20_000 {
            if vm.isWon { vm.newGame() }
            let d = dirs[(i * 7) % 4]; vmLat.append(time { _ = vm.move(d) })
            let idx = (i * 5) % 9; vmLat.append(time { _ = vm.tapTile(at: idx) })
        }
        record("GameViewModel move/tap handling latency", "FR-5/FR-6/FR-8/NFR-1", samplesMs: vmLat, budgetP95: 2)

        // 4. Win -> persist best score (UserDefaults write with full 100-entry history) — budget 16ms.
        let store = ScoreStore(defaults: freshDefaults())
        var persist: [Double] = []
        for i in 0..<300 {
            let s = ScoreRecord(moves: 20 + i % 50, elapsedSeconds: TimeInterval(30 + i % 90), dimension: 3,
                                completedAt: Date(timeIntervalSince1970: 1_000_000 + Double(i)))
            persist.append(time { _ = store.record(s) })
        }
        record("Score persistence on win (history capped at \(ScoreStore.maxHistory))", "FR-11/FR-14", samplesMs: persist, budgetP95: 16)
        var load: [Double] = []
        for _ in 0..<500 { load.append(time { _ = store.history(); _ = store.best(); _ = store.bestRecord() }) }
        record("Best-score load at launch (history + best + bestRecord)", "FR-11", samplesMs: load, budgetP95: 16)

        // 5. Concurrency: N parallel independent sessions (simulated concurrent "users") each generating + playing.
        for users in [10, 50] {
            let lock = NSLock(); var lat: [Double] = []
            let wall = time {
                DispatchQueue.concurrentPerform(iterations: users) { _ in
                    var local: [Double] = []
                    for _ in 0..<50 {
                        local.append(time {
                            var bb = Board.shuffled()
                            for k in 0..<200 { _ = bb.move(MoveDirection.allCases[k % 4]) }
                        })
                    }
                    lock.lock(); lat += local; lock.unlock()
                }
            }
            record("Parallel sessions x\(users): new game + 200 moves per op", "NFR-1", samplesMs: lat, budgetP95: 50,
                   note: String(format: "wall=%.1fms throughput=%.0f ops/s", wall, Double(users * 50) / (wall / 1000)))
        }

        // 6. First render of the full ContentView (offscreen ImageRenderer) + subsequent renders.
        let size = CGSize(width: 520, height: 640)
        var renders: [Double] = []
        for i in 0..<31 {
            let ms = time {
                let r = ImageRenderer(content: ContentView().frame(width: size.width, height: size.height))
                r.scale = 2; _ = r.nsImage
            }
            if i == 0 {
                record("First render of main window content (cold, offscreen @2x)", "NFR-1", samplesMs: [ms], budgetP95: 500, warnFactor: 0.6)
            } else { renders.append(ms) }
        }
        record("Warm full re-render of main window content (offscreen @2x)", "NFR-1", samplesMs: renders, budgetP95: 16.7,
               note: "Full-view rasterisation per frame; animations only re-layout tiles, so this is an upper bound.")

        // Board-only render (what changes during a slide).
        let bvm = GameViewModel(board: .shuffled(), store: ScoreStore(defaults: freshDefaults()))
        var br: [Double] = []
        for i in 0..<60 {
            _ = bvm.move(dirs[i % 4])
            br.append(time {
                let r = ImageRenderer(content: BoardView(viewModel: bvm).frame(width: 420, height: 420)); r.scale = 2; _ = r.nsImage
            })
        }
        record("Board re-render after a move (offscreen @2x)", "NFR-1", samplesMs: br, budgetP95: 16.7,
               note: "60 FPS frame budget = 16.7ms.")

        // 7. Animation duration configuration vs 200ms budget.
        let dur = Theme.slideDuration * 1000
        recordPlain("Tile slide spring duration configured", "NFR-1", dur <= 200 ? "pass" : "fail",
                    String(format: "Theme.slideDuration = %.0fms (budget 200ms). Note: spring(duration:) is perceptual; settle tail with bounce 0.12 may extend slightly beyond.", dur))

        // 8. Memory footprint.
        var info = mach_task_basic_info(); var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let kr = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count) } }
        if kr == KERN_SUCCESS {
            let mb = Double(info.resident_size) / 1_048_576
            recordPlain("Resident memory after all benchmarks (incl. SwiftUI/AppKit rendering)", "Arch §9 (<30MB)", mb < 30 ? "pass" : "warn",
                        String(format: "resident=%.1fMB (architecture target <30MB; harness process, not the shipped app — indicative only).", mb))
        }

        let data = try! JSONEncoder().encode(results)
        try! data.write(to: URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "perf-results.json"))
        let failed = results.filter { $0.status == "fail" }.count
        print("\nTOTAL \(results.count) FAIL \(failed) WARN \(results.filter { $0.status == "warn" }.count)")
        exit(failed == 0 ? 0 : 1)
    }
}
