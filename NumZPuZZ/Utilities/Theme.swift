import SwiftUI

/// Warm wooden palette with golden highlights.
enum Theme {
    static let darkWood = Color(red: 0.22, green: 0.12, blue: 0.06)
    static let midWood = Color(red: 0.36, green: 0.22, blue: 0.12)
    static let lightWood = Color(red: 0.86, green: 0.67, blue: 0.43)
    static let gold = Color(red: 0.95, green: 0.78, blue: 0.35)
    static let titleAccent = Color.red
    static let cream = Color(red: 0.98, green: 0.92, blue: 0.80)
    static let tileText = Color(red: 0.24, green: 0.13, blue: 0.05)

    /// Window backdrop: deep walnut.
    static let windowBackground = LinearGradient(
        colors: [Color(red: 0.30, green: 0.19, blue: 0.11), Color(red: 0.17, green: 0.10, blue: 0.05)],
        startPoint: .top, endPoint: .bottom)
    /// Recessed tray the tiles sit in.
    static let boardBackground = LinearGradient(
        colors: [midWood, Color(red: 0.25, green: 0.15, blue: 0.08)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    /// Dark brown frame around the tray.
    static let boardFrame = LinearGradient(
        colors: [Color(red: 0.45, green: 0.27, blue: 0.14), darkWood],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    static let tile = LinearGradient(
        colors: [lightWood, Color(red: 0.66, green: 0.45, blue: 0.26)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    /// Subtle horizontal grain lines layered over tiles.
    static let grain = LinearGradient(
        stops: (0..<12).map { i in
            Gradient.Stop(color: i.isMultiple(of: 2) ? .white.opacity(0.06) : .black.opacity(0.05),
                          location: Double(i) / 11)
        },
        startPoint: .top, endPoint: .bottom)
    static let panel = LinearGradient(
        colors: [Color(red: 0.42, green: 0.26, blue: 0.14), Color(red: 0.30, green: 0.18, blue: 0.09)],
        startPoint: .top, endPoint: .bottom)
    static let button = LinearGradient(
        colors: [Color(red: 0.98, green: 0.84, blue: 0.45), Color(red: 0.80, green: 0.60, blue: 0.24)],
        startPoint: .top, endPoint: .bottom)

    static let titleFont = Font.system(size: 30, weight: .bold, design: .serif)
    /// Perceived duration of a tile slide; kept within the 200ms budget.
    static let slideDuration: TimeInterval = 0.2
    /// Critically-damped-ish spring so tiles settle without overshooting into neighbours.
    static let slideAnimation = Animation.spring(duration: slideDuration, bounce: 0.12)
    static let overlayAnimation = Animation.spring(duration: 0.35, bounce: 0.25)
}

enum AccessibilityID {
    static let board = "board"
    static func tile(_ value: Int) -> String { "tile_\(value)" }
    static let titleLabel = "titleLabel"
    static let newGameButton = "newGameButton"
    static let restartButton = "restartButton"
    static let movesLabel = "movesLabel"
    static let timerLabel = "timerLabel"
    static let bestScoreLabel = "bestScoreLabel"
    static let winOverlay = "winOverlay"
    static let winMovesLabel = "winMovesLabel"
    static let winTimeLabel = "winTimeLabel"
    static let playAgainButton = "playAgainButton"
}

/// Golden, embossed button used for the game's primary actions.
struct WoodButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .serif).weight(.semibold))
            .foregroundStyle(Theme.tileText)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10).fill(Theme.button)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.darkWood.opacity(0.8), lineWidth: 1.5))
                    .shadow(color: .black.opacity(configuration.isPressed ? 0.15 : 0.4),
                            radius: configuration.isPressed ? 1 : 3, y: configuration.isPressed ? 1 : 2))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(RoundedRectangle(cornerRadius: 10))
    }
}
