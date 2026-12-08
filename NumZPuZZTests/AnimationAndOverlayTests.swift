import XCTest
@testable import NumZPuZZ

final class AnimationAndOverlayTests: XCTestCase {
    func testSlideDurationWithinBudget() {
        XCTAssertLessThanOrEqual(Theme.slideDuration, 0.2)
        XCTAssertGreaterThan(Theme.slideDuration, 0)
    }

    func testImprovementText() {
        XCTAssertEqual(WinOverlayView.improvementText([.moves, .time]), "New best moves & time!")
        XCTAssertEqual(WinOverlayView.improvementText(.moves), "New best moves!")
        XCTAssertEqual(WinOverlayView.improvementText(.time), "New best time!")
        XCTAssertNil(WinOverlayView.improvementText([]))
    }
}
