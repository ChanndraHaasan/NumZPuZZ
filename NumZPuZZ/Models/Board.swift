import Foundation

/// Direction a tile travels when it slides into the empty slot.
enum MoveDirection: CaseIterable, Sendable {
    case up, down, left, right
}

/// Immutable value model of a square sliding puzzle board.
///
/// Tiles are stored row-major. `0` represents the empty slot.
/// The solved state is `1...(n*n-1)` followed by the empty slot in the bottom-right corner.
struct Board: Equatable, Hashable, Sendable {
    static let defaultDimension = 3

    let dimension: Int
    private(set) var tiles: [Int]

    init(dimension: Int = Board.defaultDimension) {
        precondition(dimension >= 2, "Board dimension must be at least 2")
        self.dimension = dimension
        self.tiles = Array(1..<(dimension * dimension)) + [0]
    }

    init?(dimension: Int, tiles: [Int]) {
        guard dimension >= 2,
              tiles.count == dimension * dimension,
              Set(tiles) == Set(0..<(dimension * dimension)) else { return nil }
        self.dimension = dimension
        self.tiles = tiles
    }

    static func solved(dimension: Int = Board.defaultDimension) -> Board {
        Board(dimension: dimension)
    }

    var emptyIndex: Int { tiles.firstIndex(of: 0)! }

    var isSolved: Bool { self == Board.solved(dimension: dimension) }

    func position(of index: Int) -> (row: Int, column: Int) {
        (index / dimension, index % dimension)
    }

    /// Whether the tile at `index` is orthogonally adjacent to the empty slot.
    func canMove(tileAt index: Int) -> Bool {
        guard tiles.indices.contains(index), tiles[index] != 0 else { return false }
        let a = position(of: index), e = position(of: emptyIndex)
        return abs(a.row - e.row) + abs(a.column - e.column) == 1
    }

    /// Slides the tile at `index` into the empty slot. Returns `false` if the move is illegal.
    @discardableResult
    mutating func moveTile(at index: Int) -> Bool {
        guard canMove(tileAt: index) else { return false }
        tiles.swapAt(index, emptyIndex)
        return true
    }

    /// Slides the tile that would travel in `direction` into the empty slot (arrow-key semantics).
    @discardableResult
    mutating func move(_ direction: MoveDirection) -> Bool {
        let e = position(of: emptyIndex)
        let source: (Int, Int)
        switch direction {
        case .up: source = (e.row + 1, e.column)
        case .down: source = (e.row - 1, e.column)
        case .left: source = (e.row, e.column + 1)
        case .right: source = (e.row, e.column - 1)
        }
        guard (0..<dimension).contains(source.0), (0..<dimension).contains(source.1) else { return false }
        return moveTile(at: source.0 * dimension + source.1)
    }

    /// Standard parity test for sliding-puzzle solvability.
    var isSolvable: Bool {
        let values = tiles.filter { $0 != 0 }
        var inversions = 0
        for i in values.indices {
            for j in (i + 1)..<values.count where values[i] > values[j] { inversions += 1 }
        }
        if dimension % 2 == 1 { return inversions % 2 == 0 }
        let emptyRowFromBottom = dimension - position(of: emptyIndex).row
        return (inversions + emptyRowFromBottom) % 2 == 1
    }

    /// Produces a random, solvable, unsolved board.
    static func shuffled<G: RandomNumberGenerator>(dimension: Int = Board.defaultDimension,
                                                   using generator: inout G) -> Board {
        let solved = Board.solved(dimension: dimension)
        while true {
            var values = solved.tiles
            values.shuffle(using: &generator)
            guard var board = Board(dimension: dimension, tiles: values) else { continue }
            if !board.isSolvable {
                // Swapping two non-empty tiles flips parity.
                let nonEmpty = board.tiles.indices.filter { board.tiles[$0] != 0 }
                board.tiles.swapAt(nonEmpty[0], nonEmpty[1])
            }
            if !board.isSolved { return board }
        }
    }

    static func shuffled(dimension: Int = Board.defaultDimension) -> Board {
        var rng = SystemRandomNumberGenerator()
        return shuffled(dimension: dimension, using: &rng)
    }
}
