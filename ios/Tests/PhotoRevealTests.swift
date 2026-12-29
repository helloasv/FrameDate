import XCTest
@testable import FrameDate

final class PhotoRevealTests: XCTestCase {
    func testCenteredSubjectChangesThroughoutReveal() {
        let first = PhotoRevealEffects(progress: 0, width: 320)
        let middle = PhotoRevealEffects(progress: 0.5, width: 320)
        let last = PhotoRevealEffects(progress: 1, width: 320)
        XCTAssertEqual(first.subjectBlur, 1.472, accuracy: 1e-12)
        XCTAssertEqual(first.edgeBlur, 5.12, accuracy: 1e-12)
        XCTAssertEqual(first.saturation, 0.66, accuracy: 1e-12)
        XCTAssertEqual(first.contrast, 0.87, accuracy: 1e-12)
        XCTAssertEqual(first.veilOpacity, 0.085, accuracy: 1e-12)
        XCTAssertEqual(first.edgeOpacity, 0.56, accuracy: 1e-12)
        XCTAssertGreaterThan(first.subjectBlur, middle.subjectBlur)
        XCTAssertGreaterThan(middle.subjectBlur, last.subjectBlur)
        XCTAssertLessThan(first.saturation, middle.saturation)
        XCTAssertLessThan(middle.saturation, last.saturation)
        XCTAssertLessThan(first.contrast, middle.contrast)
        XCTAssertGreaterThan(first.veilOpacity, middle.veilOpacity)
    }

    func testDueAndPastPhotosHaveNoFiltering() {
        for days in [0, -1, Int.min] {
            let effects = PhotoRevealEffects(progress: PhotoRevealProgress.progress(days: days), width: 480)
            XCTAssertEqual(effects.amount, 0)
            XCTAssertEqual(effects.subjectBlur, 0)
            XCTAssertEqual(effects.edgeBlur, 0)
            XCTAssertEqual(effects.saturation, 1)
            XCTAssertEqual(effects.contrast, 1)
            XCTAssertEqual(effects.veilOpacity, 0)
            XCTAssertEqual(effects.edgeOpacity, 0)
        }
    }

    func testEffectsStayBoundedAndScaleWithPhotoWidth() {
        let phone = PhotoRevealEffects(progress: 0, width: 320)
        let compact = PhotoRevealEffects(progress: 0, width: 160)
        XCTAssertEqual(compact.subjectBlur, phone.subjectBlur / 2)
        XCTAssertEqual(compact.edgeBlur, phone.edgeBlur / 2)
        XCTAssertEqual(compact.saturation, phone.saturation)
        for progress in [-10.0, 0, 0.5, 1, 10, .nan, .infinity] {
            for width in [-100.0, 0, 160, 320, 480, 2000, .nan, .infinity] {
                let effects = PhotoRevealEffects(progress: progress, width: width)
                XCTAssertTrue((0...1).contains(effects.amount))
                XCTAssertTrue((0...2.208).contains(effects.subjectBlur))
                XCTAssertTrue((0...7.68).contains(effects.edgeBlur))
                XCTAssertTrue((0.65...1).contains(effects.saturation))
                XCTAssertTrue((0.87...1).contains(effects.contrast))
                XCTAssertTrue((0...0.085).contains(effects.veilOpacity))
                XCTAssertTrue((0...0.56).contains(effects.edgeOpacity))
            }
        }
    }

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
