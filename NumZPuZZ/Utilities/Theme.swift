import SwiftUI

/// Warm wooden palette with golden highlights.
enum Theme {
    static let boardBackground = LinearGradient(
        colors: [Color(red: 0.36, green: 0.22, blue: 0.12), Color(red: 0.25, green: 0.15, blue: 0.08)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let tile = LinearGradient(
        colors: [Color(red: 0.82, green: 0.62, blue: 0.40), Color(red: 0.66, green: 0.45, blue: 0.26)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let gold = Color(red: 0.95, green: 0.78, blue: 0.35)
    static let tileText = Color(red: 0.24, green: 0.13, blue: 0.05)
    static let slideAnimation = Animation.easeOut(duration: 0.15)
}

enum AccessibilityID {
    static let board = "board"
    static func tile(_ value: Int) -> String { "tile_\(value)" }
    static let newGameButton = "newGameButton"
    static let movesLabel = "movesLabel"
    static let timerLabel = "timerLabel"
    static let bestScoreLabel = "bestScoreLabel"
}
