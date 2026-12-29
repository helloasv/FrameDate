import XCTest
import UIKit
@testable import FrameDate

final class WatercolorTests: XCTestCase {
    func testWhitePaperIsTransparentAndPigmentStaysOpaque() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let swatches = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 80), format: format).image { renderer in
            let context = renderer.cgContext
            for (i, color) in [UIColor.white, UIColor(white: 0.93, alpha: 1), UIColor.red, UIColor.black].enumerated() {
                context.setFillColor(color.cgColor)
                context.fill(CGRect(x: i * 30, y: 0, width: 30, height: 80))
            }
        }
        let raw = try XCTUnwrap(swatches.cgImage)
        let image = try XCTUnwrap(WatercolorPaper.separate(raw)?.cgImage)
        let data = try XCTUnwrap(image.dataProvider?.data)
        let bytes = try XCTUnwrap(CFDataGetBytePtr(data))
        func channel(_ x: Int, _ c: Int) -> UInt8 { bytes[40 * image.bytesPerRow + x * 4 + c] }
        XCTAssertEqual(channel(16, 3), 0)
        XCTAssertGreaterThan(channel(46, 3), 0)
        XCTAssertLessThan(channel(46, 3), 128)
        XCTAssertGreaterThan(channel(76, 0), 240)
        XCTAssertEqual(channel(76, 3), 255)
        XCTAssertEqual(channel(105, 3), 255)
        XCTAssertEqual(channel(119, 3), 0)
        XCTAssertGreaterThan(channel(116, 3), 0)
        XCTAssertLessThan(channel(116, 3), 255)
        for x in 0..<120 {
            for component in 0...2 { XCTAssertLessThanOrEqual(channel(x, component), channel(x, 3)) }
        }
    }

    func testAllIllustrationsHaveClearBordersAndCacheSeparately() throws {
        for i in 0...7 {
            let compact = try XCTUnwrap(Artwork.image(i, compact: true))
            let cg = try XCTUnwrap(compact.cgImage)
            XCTAssertLessThanOrEqual(cg.width, 512)
            XCTAssertTrue(Artwork.image(i, compact: true) === compact)
            let data = try XCTUnwrap(cg.dataProvider?.data)
            let bytes = try XCTUnwrap(CFDataGetBytePtr(data))
            for y in 0..<cg.height {
                XCTAssertEqual(bytes[y * cg.bytesPerRow + 3], 0)
                XCTAssertEqual(bytes[y * cg.bytesPerRow + (cg.width - 1) * 4 + 3], 0)
            }
        }
    }

    func testCoverTiesMatchAtLocalMidnight() throws {
        let today = try CivilDay("2027-02-06")
        let early = FrameEvent(id: UUID(uuidString: "10000000-0000-0000-0000-000000000000")!, title: "A", date: "2027-02-05")
        var late = FrameEvent(id: UUID(uuidString: "20000000-0000-0000-0000-000000000000")!, title: "B", date: "2027-02-07")
        XCTAssertTrue(early.precedes(late, today: today))
        XCTAssertFalse(late.precedes(early, today: today))
        XCTAssertTrue(late.precedes(early, today: try today.adding(1)))
        late.pinned = true
        XCTAssertTrue(late.precedes(early, today: today))
    }
}
