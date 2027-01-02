import XCTest
@testable import Auvio

final class AuraCurveTests: XCTestCase {
    func testBeadFollowsFingerAndBannerAcrossPhoneWidths() {
        for width: CGFloat in [320, 375, 390, 414, 430, 620] {
            let rail = width - 2 * NowPlayingLayout.gutter
            for step in 0...100 {
                let fraction = Double(step) / 100
                let point = AuraCurve.point(at: fraction, width: rail)
                XCTAssertEqual(point.x, CGFloat(fraction) * rail, accuracy: 0.001)
                let x = point.x + NowPlayingLayout.gutter
                let u = 2 * x / width - 1
                let edge = AuraCurve.middle - AuraCurve.bannerDrop(width: width) * u * u
                XCTAssertEqual(point.y, edge, accuracy: 0.001)
                XCTAssertTrue((0...AuraCurve.height).contains(point.y))
            }
        }
    }

    func testDragClampsAtBothEndsAndDockDoesNotDivideByZero() {
        XCTAssertEqual(AuraCurve.point(at: -0.1, width: 354).x, 0)
        XCTAssertEqual(AuraCurve.point(at: 1.1, width: 354).x, 354)
        XCTAssertEqual(AuraCurve.point(at: 0.5, width: 354).y, AuraCurve.middle)
        XCTAssertEqual(AuraCurve.bannerDrop(width: 60), 0)
    }
}
