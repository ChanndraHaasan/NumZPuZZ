import Foundation

/// Personal bests for one board size. Each metric is tracked independently:
/// `minMoves` and `fastestSeconds` may come from different games.
struct BestScoreRecord: Codable, Equatable, Sendable {
    let dimension: Int
    private(set) var minMoves: Int
    private(set) var fastestSeconds: TimeInterval

    /// Which metrics a submitted result improved.
    struct Improvement: OptionSet, Equatable, Sendable {
        let rawValue: Int
        static let moves = Improvement(rawValue: 1 << 0)
        static let time = Improvement(rawValue: 1 << 1)
    }

    init(dimension: Int = Board.defaultDimension, minMoves: Int, fastestSeconds: TimeInterval) {
        self.dimension = dimension
        self.minMoves = minMoves
        self.fastestSeconds = fastestSeconds
    }

    init(first score: ScoreRecord) {
        self.init(dimension: score.dimension, minMoves: score.moves, fastestSeconds: score.elapsedSeconds)
    }

    /// Merges a completed game, returning which metrics were strictly improved.
    @discardableResult
    mutating func merge(_ score: ScoreRecord) -> Improvement {
        var improved: Improvement = []
        if score.moves < minMoves {
            minMoves = score.moves
            improved.insert(.moves)
        }
        if score.elapsedSeconds < fastestSeconds {
            fastestSeconds = score.elapsedSeconds
            improved.insert(.time)
        }
        return improved
    }
}
