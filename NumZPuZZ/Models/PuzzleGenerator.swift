import Foundation

/// Generates scrambled boards that are solvable by construction.
///
/// Starting from the solved state, the generator performs a random walk of legal slides.
/// Because every slide is reversible, the result is always reachable from (and back to) the solved state.
enum PuzzleGenerator {
    /// Minimum number of legal slides applied to the solved board.
    static let minimumSlides = 1_000

    static func generate<G: RandomNumberGenerator>(dimension: Int = Board.defaultDimension,
                                                   slides: Int = PuzzleGenerator.minimumSlides,
                                                   using generator: inout G) -> Board {
        let count = max(slides, minimumSlides)
        while true {
            var board = Board.solved(dimension: dimension)
            var previous: MoveDirection?
            var performed = 0
            while performed < count {
                // Skip the move that would immediately undo the previous slide.
                let candidates = MoveDirection.allCases.filter { $0 != previous?.opposite }
                guard let direction = candidates.randomElement(using: &generator) else { continue }
                if board.move(direction) {
                    previous = direction
                    performed += 1
                }
            }
            if !board.isSolved { return board }
        }
    }

    static func generate(dimension: Int = Board.defaultDimension) -> Board {
        var rng = SystemRandomNumberGenerator()
        return generate(dimension: dimension, using: &rng)
    }
}

extension MoveDirection {
    var opposite: MoveDirection {
        switch self {
        case .up: .down
        case .down: .up
        case .left: .right
        case .right: .left
        }
    }
}
