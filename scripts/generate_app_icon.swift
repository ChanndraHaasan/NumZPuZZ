// Renders the NumZPuZZ app icon PNGs into the AppIcon asset catalog.
// Usage (from repo root): swift scripts/generate_app_icon.swift
import AppKit

let outputDir = URL(fileURLWithPath: "NumZPuZZ/Resources/Assets.xcassets/AppIcon.appiconset")

func render(size: Int) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let inset = s * 0.1
    let boardRect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let board = NSBezierPath(roundedRect: boardRect, xRadius: s * 0.18, yRadius: s * 0.18)
    NSGradient(starting: NSColor(red: 0.42, green: 0.26, blue: 0.14, alpha: 1),
               ending: NSColor(red: 0.25, green: 0.15, blue: 0.08, alpha: 1))!.draw(in: board, angle: -45)

    let pad = boardRect.width * 0.06, gap = boardRect.width * 0.035
    let cell = (boardRect.width - pad * 2 - gap * 2) / 3
    let gold = NSColor(red: 0.95, green: 0.78, blue: 0.35, alpha: 1)
    for i in 0..<8 {
        let row = i / 3, col = i % 3
        let rect = NSRect(x: boardRect.minX + pad + CGFloat(col) * (cell + gap),
                          y: boardRect.maxY - pad - cell - CGFloat(row) * (cell + gap),
                          width: cell, height: cell)
        let tile = NSBezierPath(roundedRect: rect, xRadius: cell * 0.14, yRadius: cell * 0.14)
        NSGradient(starting: NSColor(red: 0.85, green: 0.65, blue: 0.42, alpha: 1),
                   ending: NSColor(red: 0.66, green: 0.45, blue: 0.26, alpha: 1))!.draw(in: tile, angle: -45)
        gold.setStroke(); tile.lineWidth = max(1, s * 0.006); tile.stroke()
        if size >= 64 {
            let text = "\(i + 1)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: cell * 0.55, weight: .heavy),
                .foregroundColor: NSColor(red: 0.24, green: 0.13, blue: 0.05, alpha: 1)]
            let ts = text.size(withAttributes: attrs)
            text.draw(at: NSPoint(x: rect.midX - ts.width / 2, y: rect.midY - ts.height / 2), withAttributes: attrs)
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 64, 128, 256, 512, 1024] {
    try render(size: size).write(to: outputDir.appendingPathComponent("icon_\(size).png"))
}
print("App icons written to \(outputDir.path)")
