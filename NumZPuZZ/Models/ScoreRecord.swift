import Foundation

/// A completed game result. Kept as history (owner requirement: "Maintain History").
struct ScoreRecord: Codable, Equatable, Hashable, Identifiable, Sendable {
    let id: UUID
    let moves: Int
    let elapsedSeconds: TimeInterval
    let dimension: Int
    let completedAt: Date

    init(id: UUID = UUID(), moves: Int, elapsedSeconds: TimeInterval,
         dimension: Int = Board.defaultDimension, completedAt: Date = Date()) {
        self.id = id
        self.moves = moves
        self.elapsedSeconds = elapsedSeconds
        self.dimension = dimension
        self.completedAt = completedAt
    }

    /// Fewer moves wins; ties are broken by faster time.
    func isBetter(than other: ScoreRecord) -> Bool {
        if moves != other.moves { return moves < other.moves }
        return elapsedSeconds < other.elapsedSeconds
    }
}
