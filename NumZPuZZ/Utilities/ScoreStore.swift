import Foundation

/// Persists score history and personal bests locally in UserDefaults
/// (sandboxed app container; no network).
struct ScoreStore {
    static let historyKey = "com.numzpuzz.scoreHistory"
    static let bestKeyPrefix = "com.numzpuzz.bestScore."
    static let maxHistory = 100

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func bestKey(dimension: Int) -> String { bestKeyPrefix + "\(dimension)" }

    func history(dimension: Int = Board.defaultDimension) -> [ScoreRecord] {
        allHistory().filter { $0.dimension == dimension }
    }

    /// The single best game (fewest moves, ties broken by time) from history.
    func best(dimension: Int = Board.defaultDimension) -> ScoreRecord? {
        history(dimension: dimension).min { $0.isBetter(than: $1) }
    }

    /// Independent minimum-moves and fastest-time records. Falls back to deriving
    /// them from history if no dedicated record has been stored yet.
    func bestRecord(dimension: Int = Board.defaultDimension) -> BestScoreRecord? {
        if let data = defaults.data(forKey: Self.bestKey(dimension: dimension)),
           let record = try? JSONDecoder().decode(BestScoreRecord.self, from: data),
           record.dimension == dimension {
            return record
        }
        return Self.derive(from: history(dimension: dimension))
    }

    /// Appends a record to history (keeping the most recent `maxHistory`) and
    /// updates personal bests. Returns which best metrics were improved.
    @discardableResult
    func record(_ score: ScoreRecord) -> BestScoreRecord.Improvement {
        var all = allHistory()
        all.append(score)
        all.sort { $0.completedAt > $1.completedAt }
        if all.count > Self.maxHistory { all = Array(all.prefix(Self.maxHistory)) }
        if let data = try? JSONEncoder().encode(all) {
            defaults.set(data, forKey: Self.historyKey)
        }

        let improved: BestScoreRecord.Improvement
        var best: BestScoreRecord
        if var existing = bestRecord(dimension: score.dimension) {
            improved = existing.merge(score)
            best = existing
        } else {
            best = BestScoreRecord(first: score)
            improved = [.moves, .time]
        }
        if let data = try? JSONEncoder().encode(best) {
            defaults.set(data, forKey: Self.bestKey(dimension: score.dimension))
        }
        return improved
    }

    private func allHistory() -> [ScoreRecord] {
        guard let data = defaults.data(forKey: Self.historyKey),
              let records = try? JSONDecoder().decode([ScoreRecord].self, from: data) else { return [] }
        return records
    }

    private static func derive(from records: [ScoreRecord]) -> BestScoreRecord? {
        guard let first = records.first else { return nil }
        var best = BestScoreRecord(first: first)
        for record in records.dropFirst() { best.merge(record) }
        return best
    }
}
