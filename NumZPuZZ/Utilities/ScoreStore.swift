import Foundation

/// Persists score history locally in UserDefaults (sandboxed app container; no network).
struct ScoreStore {
    static let historyKey = "com.numzpuzz.scoreHistory"
    static let maxHistory = 100

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func history(dimension: Int = Board.defaultDimension) -> [ScoreRecord] {
        guard let data = defaults.data(forKey: Self.historyKey),
              let records = try? JSONDecoder().decode([ScoreRecord].self, from: data) else { return [] }
        return records.filter { $0.dimension == dimension }
    }

    func best(dimension: Int = Board.defaultDimension) -> ScoreRecord? {
        history(dimension: dimension).min { $0.isBetter(than: $1) }
    }

    /// Appends a record, keeping the most recent `maxHistory` entries.
    func record(_ score: ScoreRecord) {
        var all: [ScoreRecord] = []
        if let data = defaults.data(forKey: Self.historyKey),
           let decoded = try? JSONDecoder().decode([ScoreRecord].self, from: data) {
            all = decoded
        }
        all.append(score)
        all.sort { $0.completedAt > $1.completedAt }
        if all.count > Self.maxHistory { all = Array(all.prefix(Self.maxHistory)) }
        if let data = try? JSONEncoder().encode(all) {
            defaults.set(data, forKey: Self.historyKey)
        }
    }
}
