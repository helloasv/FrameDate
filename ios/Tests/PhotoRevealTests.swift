import XCTest
import SwiftUI
import UIKit
@testable import FrameDate

final class PhotoRevealTests: XCTestCase {
    func testCrispOriginalContributesAtEveryRevealStage() {
        // Expected original weights are independent of blur radius or color tuning.
        let stages: [(Double, Double, Double)] = [
            (0, 0.10, 0.044), (0.25, 0.325, 0.1885),
            (0.5, 0.55, 0.396), (0.75, 0.775, 0.6665), (1, 1, 1)
        ]
        for (progress, centerWeight, edgeWeight) in stages {
            let effects = PhotoRevealEffects(progress: progress, width: 320)
            XCTAssertEqual(1 - effects.subjectOpacity, centerWeight, accuracy: 1e-12)
            XCTAssertEqual((1 - effects.subjectOpacity) * (1 - effects.edgeOpacity), edgeWeight, accuracy: 1e-12)
            XCTAssertEqual(effects.subjectBlur, 2.24, accuracy: 1e-12)
            XCTAssertEqual(effects.edgeBlur, 5.12, accuracy: 1e-12)
            XCTAssertEqual(effects.saturation, 0.62)
            XCTAssertEqual(effects.contrast, 0.83)
            XCTAssertEqual(effects.veilOpacity, 0.10)
        }
    }

    func testDueAndPastPhotosHaveNoFiltering() {
        for days in [0, -1, Int.min] {
            let effects = PhotoRevealEffects(progress: PhotoRevealProgress.progress(days: days), width: 480)
            XCTAssertEqual(effects.amount, 0)
            // Fixed filter values belong only to the omitted overlay copies.
            XCTAssertEqual(effects.subjectOpacity, 0)
            XCTAssertEqual(effects.edgeOpacity, 0)
            XCTAssertEqual((1 - effects.subjectOpacity) * (1 - effects.edgeOpacity), 1)
        }
    }

    @MainActor func testDueAndPastRenderingMatchesUnfilteredOriginal() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            UIColor.systemYellow.setFill()
            context.fill(CGRect(x: 23, y: 19, width: 18, height: 26))
        }
        let original = ImageRenderer(content: Image(uiImage: image).resizable().scaledToFill()
            .frame(width: 64, height: 64).clipped())
        original.scale = 1
        let expected = try XCTUnwrap(original.uiImage?.pngData())
        for days in [0, -1, Int.min] {
            let revealed = ImageRenderer(content: RevealingPhoto(image: image, days: days, compact: true)
                .frame(width: 64, height: 64))
            revealed.scale = 1
            XCTAssertEqual(try XCTUnwrap(revealed.uiImage?.pngData()), expected)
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
                XCTAssertTrue((0...3.36).contains(effects.subjectBlur))
                XCTAssertTrue((0...7.68).contains(effects.edgeBlur))
                XCTAssertEqual(effects.saturation, 0.62)
                XCTAssertEqual(effects.contrast, 0.83)
                XCTAssertEqual(effects.veilOpacity, 0.10)
                XCTAssertTrue((0...0.90).contains(effects.subjectOpacity))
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
            let before = PhotoRevealEffects(progress: today, width: 320)
            let after = PhotoRevealEffects(progress: tomorrow, width: 320)
            XCTAssertEqual(before.subjectOpacity - after.subjectOpacity, 0.90 / 365, accuracy: 1e-12)
            XCTAssertEqual(before.edgeOpacity - after.edgeOpacity, 0.56 / 365, accuracy: 1e-12)
            XCTAssertEqual(before.subjectBlur, after.subjectBlur)
            XCTAssertEqual(before.edgeBlur, after.edgeBlur)
        }
    }

    func testPreviewOpacityIsContinuousBetweenFramesAndAtDueDate() {
        let step = 1.0 / 120
        for frame in 0..<840 {
            let elapsed = PhotoRevealProgress.initialHold + Double(frame) * step
            let before = PhotoRevealEffects(progress: PhotoRevealProgress.preview(at: elapsed), width: 320)
            let after = PhotoRevealEffects(progress: PhotoRevealProgress.preview(at: elapsed + step), width: 320)
            XCTAssertEqual(before.subjectOpacity - after.subjectOpacity, 0.90 * step / 7, accuracy: 1e-12)
            XCTAssertEqual(before.edgeOpacity - after.edgeOpacity, 0.56 * step / 7, accuracy: 1e-12)
        }
        let almostDue = PhotoRevealEffects(progress: 1 - 1e-9, width: 320)
        XCTAssertLessThan(almostDue.subjectOpacity, 1e-9)
        XCTAssertLessThan(almostDue.edgeOpacity, 1e-9)
        let finalDay = PhotoRevealEffects(progress: PhotoRevealProgress.progress(days: 1), width: 320)
        XCTAssertEqual(1 - finalDay.subjectOpacity, 1 - 0.90 / 365, accuracy: 1e-12)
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
