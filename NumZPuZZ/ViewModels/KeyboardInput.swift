import SwiftUI

extension MoveDirection {
    /// Maps an arrow key to the direction the adjacent tile slides. Returns `nil` for any other key.
    init?(arrowKey key: KeyEquivalent) {
        switch key {
        case .upArrow: self = .up
        case .downArrow: self = .down
        case .leftArrow: self = .left
        case .rightArrow: self = .right
        default: return nil
        }
    }
}
