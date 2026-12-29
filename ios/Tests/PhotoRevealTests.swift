import XCTest
@testable import FrameDate

final class PhotoRevealTests: XCTestCase {
    func testFirstDayAndDueDayEndpoints() {
        XCTAssertEqual(PhotoRevealProgress.progress(days: 365), 0)
        XCTAssertEqual(PhotoRevealProgress.progress(days: 0), 1)
        XCTAssertEqual(PhotoRevealProgress.progress(days: -1), 1)
    }

    func testPreviewHoldAndProgressEvenWhenFramesAreSkipped() {
        XCTAssertEqual(PhotoRevealProgress.preview(at: -1), 0)
        XCTAssertEqual(PhotoRevealProgress.preview(at: 0.5), 0)
        XCTAssertEqual(PhotoRevealProgress.preview(at: 4.15), 0.5, accuracy: 1e-9)
        XCTAssertEqual(PhotoRevealProgress.preview(at: 7.75), 1)
        XCTAssertEqual(PhotoRevealProgress.preview(at: PhotoRevealProgress.total - 0.1), 1)
        XCTAssertEqual(PhotoRevealProgress.preview(at: 98), 1)
    }

    func testDatesOutsideRevealYearStayBounded() {
        XCTAssertEqual(PhotoRevealProgress.progress(days: Int.max), 0)
        XCTAssertEqual(PhotoRevealProgress.progress(days: Int.min), 1)
    }

    func testEveryCivilDayRevealsContinuouslyThroughFinalDay() {
        for days in 1...365 {
            let today = PhotoRevealProgress.progress(days: days)
            let tomorrow = PhotoRevealProgress.progress(days: days - 1)
            XCTAssertGreaterThan(tomorrow, today)
            XCTAssertEqual(tomorrow - today, 1.0 / 365, accuracy: 1e-12)
        }
    }

    func testSignedDistanceAcrossLeapDayAndDueDate() throws {
        let target = try CivilDay("2028-03-01")
        let before = try CivilDay("2028-02-28")
        XCTAssertEqual(PhotoRevealProgress.progress(days: before.distance(to: target)), 363.0 / 365, accuracy: 1e-12)
        XCTAssertEqual(PhotoRevealProgress.progress(days: target.distance(to: target)), 1)
        let after = try CivilDay("2028-03-02")
        XCTAssertEqual(PhotoRevealProgress.progress(days: after.distance(to: target)), 1)
    }
}
