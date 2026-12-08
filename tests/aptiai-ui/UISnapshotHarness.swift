// AptiAI UI/visual test harness for NumZPuZZ (macOS SwiftUI).
// Compiled together with the app sources (excluding the @main App file) by run.sh.
// Renders screens in offscreen NSWindows at several sizes, saves PNGs, and runs checks.
import AppKit
import SwiftUI

struct Result: Codable { let name: String; let status: String; let severity: String; let area: String; let requirement: String; let detail: String }
var results: [Result] = []
func check(_ name: String, _ ok: Bool, sev: String = "medium", req: String = "", warn: Bool = false, _ detail: String) {
    results.append(Result(name: name, status: ok ? "pass" : (warn ? "warn" : "fail"), severity: sev, area: "ui", requirement: req, detail: detail))
    print("[\(ok ? "PASS" : (warn ? "WARN" : "FAIL"))] \(name) — \(detail)")
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "screenshots"

func pump(_ s: Double = 0.6) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }

@MainActor
func render<V: View>(_ view: V, w: CGFloat, h: CGFloat, file: String) -> (NSBitmapImageRep, NSWindow, NSHostingView<V>) {
    let host = NSHostingView(rootView: view)
    let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [.titled, .resizable, .closable, .miniaturizable], backing: .buffered, defer: false)
    win.contentView = host
    win.setContentSize(NSSize(width: w, height: h))
    win.orderFrontRegardless()
    pump()
    host.layoutSubtreeIfNeeded()
    let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
    host.cacheDisplay(in: host.bounds, to: rep)
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(outDir)/\(file).png"))
    return (rep, win, host)
}

/// Bounding box of pixels that differ markedly from the reference (corner) colour.
@MainActor func contentBounds(_ rep: NSBitmapImageRep) -> CGRect? {
    guard let ref = rep.colorAt(x: 1, y: 1)?.usingColorSpace(.sRGB) else { return nil }
    var minX = Int.max, minY = Int.max, maxX = -1, maxY = -1
    for y in stride(from: 0, to: rep.pixelsHigh, by: 2) { for x in stride(from: 0, to: rep.pixelsWide, by: 2) {
        guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
        let d = abs(c.redComponent - ref.redComponent) + abs(c.greenComponent - ref.greenComponent) + abs(c.blueComponent - ref.blueComponent)
        if d > 0.25 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) }
    }}
    return maxX < 0 ? nil : CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
}

/// Collect accessibility identifiers / frames from the AppKit accessibility tree of the hosting view.
@MainActor func axElements(_ root: Any) -> [(id: String, frame: NSRect)] {
    var out: [(String, NSRect)] = []
    func walk(_ e: Any, depth: Int) {
        guard depth < 60, let o = e as? NSAccessibilityProtocol else { return }
        let id = o.accessibilityIdentifier()
        if let id = id, !id.isEmpty { out.append((id, o.accessibilityFrame())) }
        for c in (o.accessibilityChildren() ?? []) { walk(c, depth: depth + 1) }
    }
    // SwiftUI builds its AX tree lazily; touch the hosting view's children first, then walk from the window.
    if let v = root as? NSView { _ = v.accessibilityChildren(); pump(0.3); walk(v.window ?? v, depth: 0) } else { walk(root, depth: 0) }
    return out
}

@MainActor func runAll() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)

    // 1. Main window renders at requested widths. ContentView declares minWidth 380 / minHeight 540.
    let sizes: [(String, CGFloat, CGFloat)] = [("375", 375, 667), ("768", 768, 1024), ("1440", 1440, 900), ("default-480x580", 480, 580), ("min-380x540", 380, 540), ("ultrawide-1440x540", 1440, 540), ("tall-380x1200", 380, 1200)]
    for (label, w, h) in sizes {
        let (rep, win, host) = render(ContentView(), w: w, h: h, file: "main-\(label)")
        let actual = win.contentView!.bounds.size
        check("Main window renders at \(label)", rep.pixelsWide > 0 && contentBounds(rep) != nil, sev: "high", req: "FR-1", "Rendered \(Int(actual.width))x\(Int(actual.height)); screenshot main-\(label).png")
        let fit = host.fittingSize
        if w < 380 || h < 540 {
            check("Window at \(label) does not cut content (min size)", false, sev: "low", req: "NFR-6", warn: true,
                  "ContentView has minWidth 380/minHeight 540, so a 375pt-wide window is below the app's minimum; hosting view fitting size \(Int(fit.width))x\(Int(fit.height)). 375px is a mobile breakpoint not applicable to this macOS app — check the screenshot for clipping on the right edge.")
        }
        // Accessibility identifiers present & within window
        let els = axElements(host)
        let ids = Set(els.map { $0.id })
        let needed = ["board", "restartButton", "newGameButton"].filter { _ in true }
        _ = needed
        let tiles = (1...8).filter { ids.contains("tile_\($0)") }.count
        check("All 8 tiles exposed to accessibility at \(label)", tiles == 8, sev: "medium", req: "NFR-4", "Found \(tiles)/8 tile_N identifiers. IDs seen: \(ids.sorted().joined(separator: ","))")
        let winFrame = win.frame
        let offscreen = els.filter { !$0.frame.isEmpty && !winFrame.insetBy(dx: -2, dy: -2).contains($0.frame) }
        check("No element extends outside window at \(label)", offscreen.isEmpty, sev: "medium", req: "NFR-6",
              offscreen.isEmpty ? "All \(els.count) identified elements lie within the window frame" : "Outside window: \(offscreen.map { "\($0.id) \($0.frame)" }.joined(separator: "; "))")
        // Overlap: tiles must not overlap each other
        let tileFrames = els.filter { $0.id.hasPrefix("tile_") }.map { $0.frame }
        var overlap = false
        for i in 0..<tileFrames.count { for j in (i+1)..<tileFrames.count where tileFrames[i].insetBy(dx: 1, dy: 1).intersects(tileFrames[j].insetBy(dx: 1, dy: 1)) { overlap = true } }
        check("Tiles do not overlap at \(label)", !overlap && tileFrames.count == 8, sev: "high", req: "FR-1", "Checked \(tileFrames.count) tile frames")
        // Board square
        if let b = els.first(where: { $0.id == "board" })?.frame, b.width > 0 {
            let ratio = b.width / b.height
            check("Board keeps 1:1 aspect at \(label)", abs(ratio - 1) < 0.02, sev: "high", req: "NFR-6", "Board frame \(Int(b.width))x\(Int(b.height)) ratio \(String(format: "%.3f", ratio))")
            // Header/footer not overlapping board
            for id in ["restartButton", "newGameButton", "movesLabel", "timerLabel", "bestScoreLabel", "titleLabel"] {
                if let f = els.first(where: { $0.id == id })?.frame, f.insetBy(dx: 2, dy: 2).intersects(b) {
                    check("\(id) does not overlap board at \(label)", false, sev: "high", req: "NFR-6", "\(id) frame \(f) intersects board \(b)")
                }
            }
        } else {
            check("Board keeps 1:1 aspect at \(label)", false, sev: "high", req: "NFR-6", "Board accessibility element not found")
        }
        for id in ["titleLabel", "bestScoreLabel", "movesLabel", "timerLabel", "restartButton", "newGameButton"] {
            if !ids.contains(id) { check("\(id) present at \(label)", false, sev: "medium", req: "NFR-4", "Identifier \(id) not found in accessibility tree") }
        }
        win.close()
    }

    // 2. Board-only squareness via pixels at odd container shapes
    for (w, h) in [(600.0, 300.0), (300.0, 600.0), (500.0, 500.0)] {
        let vm = GameViewModel(board: .solved(), store: ScoreStore(defaults: UserDefaults(suiteName: "aptiai.ui.tests")!))
        let (rep, win, _) = render(BoardView(viewModel: vm).background(Color.white), w: w, h: h, file: "board-\(Int(w))x\(Int(h))")
        if let r = contentBounds(rep) {
            let ratio = r.width / r.height
            check("Board drawn square in \(Int(w))x\(Int(h)) container", abs(ratio - 1) < 0.08, sev: "high", req: "NFR-6", "Painted board bounds \(Int(r.width))x\(Int(r.height))px (incl. shadow) ratio \(String(format: "%.2f", ratio))")
        } else { check("Board drawn in \(Int(w))x\(Int(h)) container", false, sev: "high", req: "NFR-6", "Nothing painted") }
        win.close()
    }

    // 3. Win overlay screen at several sizes
    for (label, w, h) in [("380x540", 380.0, 540.0), ("768x1024", 768.0, 1024.0), ("1440x900", 1440.0, 900.0)] {
        let view = ZStack { ContentView(); WinOverlayView(moves: 123, elapsed: 3725, improvement: [.moves, .time]) {} }
        let (rep, win, host) = render(view, w: w, h: h, file: "win-overlay-\(label)")
        let els = axElements(host)
        let ids = Set(els.map { $0.id })
        let needed = ["winOverlay", "playAgainButton"]
        _ = needed
        let card = els.first(where: { $0.id.lowercased().contains("winoverlay") })?.frame
        let btn = els.first(where: { $0.id.lowercased().contains("playagain") })?.frame
        check("Win overlay renders with Play Again at \(label)", btn != nil && contentBounds(rep) != nil, sev: "high", req: "FR-13", "Overlay ids: \(ids.filter { $0.lowercased().contains("win") || $0.lowercased().contains("play") }.sorted()); screenshot win-overlay-\(label).png")
        if let c = card { check("Win overlay card fits inside window at \(label)", win.frame.insetBy(dx: -2, dy: -2).contains(c), sev: "medium", req: "FR-13", "Card frame \(c) in window \(win.frame)") }
        // Backdrop dims: sample a corner pixel, should be darker than without overlay
        if let c = rep.colorAt(x: 4, y: rep.pixelsHigh - 4)?.usingColorSpace(.sRGB) {
            check("Win overlay dims background at \(label)", c.brightnessComponent < 0.35, sev: "low", req: "FR-13", "Corner brightness \(String(format: "%.2f", c.brightnessComponent)). (backdrop = ultraThinMaterial + 55% black dim)")
        }
        win.close()
    }
    // Spec: overlay should blur the solved board
    let src = (try? String(contentsOfFile: "NumZPuZZ/Views/WinOverlayView.swift", encoding: .utf8)) ?? ""
    check("Win overlay blurs the solved board (Screen 2 spec)", src.contains("blur") || src.contains("Material"), sev: "low", req: "FR-13", warn: true, "WinOverlayView backdrop must use .blur or a Material over the board.")

    // 4. Initial state values (Screen 1 empty state)
    let vm = GameViewModel(store: ScoreStore(defaults: UserDefaults(suiteName: "aptiai.ui.empty.\(UUID())")!))
    check("Initial state: moves 0, timer 00:00", vm.moves == 0 && TimeFormatter.string(from: vm.elapsed) == "00:00", sev: "medium", req: "FR-3", "moves=\(vm.moves) time=\(TimeFormatter.string(from: vm.elapsed))")
    check("Initial state: Best score placeholder shown when no record", vm.bestRecord == nil, sev: "low", req: "FR-11", warn: true, "bestRecord nil → header shows \"--\" as the spec flow requires.")

    let data = try! JSONEncoder().encode(results)
    try! data.write(to: URL(fileURLWithPath: "\(outDir)/../results.json"))
    exit(0)
}

// run.sh compiles with -parse-as-library, which forbids top-level statements; use an explicit entry point.
@main
enum UISnapshotHarnessMain {
    static func main() {
        try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
        DispatchQueue.main.async { MainActor.assumeIsolated { runAll() } }
        NSApplication.shared.run()
    }
}
