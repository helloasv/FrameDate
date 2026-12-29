import XCTest
import UIKit
@testable import FrameDate

final class DateTests: XCTestCase {
    func testGlobalRegionResolutionAndOptionalMetadata() throws {
        var catalog = Catalog(version: 1, days: ["JP": [:]], cards: [], picks: [:])
        catalog.zones = ["Asia/Tokyo": "JP"]
        var p = Preferences(); p.timeZone = "Asia/Tokyo"
        XCTAssertEqual(catalog.region(for: p, deviceRegion: "CN"), "JP")
        p.timeZone = "Africa/Abidjan"
        XCTAssertNil(catalog.region(for: p, deviceRegion: "CN"))
        catalog.zones?[TimeZone.current.identifier] = "GB"
        p.timeZone = "device"
        XCTAssertEqual(catalog.region(for: p, deviceRegion: "CN"), "GB")
        catalog.zones = nil
        XCTAssertEqual(catalog.region(for: p, deviceRegion: "JP"), "JP")
        XCTAssertNil(catalog.region(for: p, deviceRegion: nil))
        p.region = "none"; XCTAssertNil(catalog.region(for: p, deviceRegion: "CN"))
        p.region = "FR"; XCTAssertEqual(catalog.region(for: p), "FR")
        var a = Archive(); a.preferences = p; XCTAssertNoThrow(try a.validate())
        a.preferences.region = "auto"; XCTAssertNoThrow(try a.validate())
        a.preferences.region = "fr"; XCTAssertThrowsError(try a.validate())
        let raw = Data(#"{"id":"original","tag":"everyday","art":0,"zh":"中文","en":"English","by":"作者","layout":"sky","seal":"读诗","original":"اصل","lang":"fa","aside":"旁白","source":"出处"}"#.utf8)
        let card = try JSONDecoder().decode(DailyCard.self, from: raw)
        XCTAssertEqual(card.distinctOriginal, "اصل"); XCTAssertTrue(card.originalIsRTL)
        XCTAssertNil(catalog.sourceURL(for: card))
        catalog.sources = ["出处": "https://example.org/poem"]
        XCTAssertEqual(catalog.sourceURL(for: card)?.absoluteString, "https://example.org/poem")
        for rawURL in ["file:///tmp/source", "http://example.org/", "https://fake@example.org/"] {
            catalog.sources = ["出处": rawURL]
            XCTAssertNil(catalog.sourceURL(for: card))
        }
        let old = Data(#"{"id":"old","tag":"everyday","art":0,"zh":"中文","en":"English","by":"作者","layout":"sky","seal":"读诗"}"#.utf8)
        XCTAssertNil(try JSONDecoder().decode(DailyCard.self, from: old).original)
    }
    func testBundledArtworkAndCatalog() throws {
        let appBundle = Bundle.main
        for (name, ext) in [("sunrise", "jpg"), ("poetry", "webp"), ("season", "webp"), ("catalog", "json")] {
            XCTAssertNotNil(appBundle.url(forResource: name, withExtension: ext), name)
        }
        let url = try XCTUnwrap(appBundle.url(forResource: "catalog", withExtension: "json"))
        let catalog = try Catalog.validated(Data(contentsOf: url))
        XCTAssertFalse(catalog.cards.isEmpty)
        XCTAssertTrue(catalog.cards.allSatisfy { catalog.sourceURL(for: $0) != nil })
        for index in 0...7 { XCTAssertNotNil(Artwork.image(index), "art \(index)") }
        for (file, postScript) in [("DayInk", "DayInk-Regular"), ("DayNote", "DayNote-Regular"), ("DayLatin", "DayLatin-Regular")] {
            XCTAssertNotNil(appBundle.url(forResource: file, withExtension: "ttf"), file)
            XCTAssertNotNil(UIFont(name: postScript, size: 20), "Font registration: \(postScript)")
        }
        XCTAssertNotNil(appBundle.url(forResource: "Notices", withExtension: "txt"))
    }
    func testSharedCivilDateCases() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "date-cases", withExtension: "json"))
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let cases = try XCTUnwrap(root["cases"] as? [[String: Any]])
        XCTAssertEqual(cases.count, 25)
        for item in cases {
            let id = try XCTUnwrap(item["id"] as? String)
            let args = try XCTUnwrap(item["args"] as? [Any])
            switch item["op"] as? String {
            case "valid": XCTAssertEqual((try? CivilDay(args[0] as! String)) != nil, item["expected"] as? Bool, id)
            case "add": XCTAssertEqual(try CivilDay(args[0] as! String).adding(args[1] as! Int).text, item["expected"] as? String, id)
            case "diff": XCTAssertEqual(try CivilDay(args[0] as! String).distance(to: CivilDay(args[1] as! String)), item["expected"] as? Int, id)
            case "describe":
                let input = args[0] as! [String: Any]
                var event = FrameEvent(title: id, date: input["date"] as! String)
                event.annual = input["annual"] as! Bool; event.leap = input["leap"] as? String ?? "feb28"
                let result = try event.describe(today: CivilDay(args[1] as! String))
                let expected = item["expected"] as! [String: Any]
                XCTAssertEqual(result.target.text, expected["target"] as? String, id)
                XCTAssertEqual(result.days, expected["days"] as? Int, id)
                XCTAssertEqual(result.elapsed, expected["elapsed"] as? Int, id)
                XCTAssertEqual(result.years, expected["years"] as? Int, id)
                XCTAssertEqual(result.label, expected["label"] as? String, id)
            default: XCTFail("Unknown case \(id)")
            }
        }
    }
    func testSelectedTimezoneAndDSTAreCivilDays() throws {
        XCTAssertThrowsError(try CivilDay("+026-02-01"))
        XCTAssertThrowsError(try CivilDay("2026-+2-01"))
        let instant = ISO8601DateFormatter().date(from: "2026-03-08T01:00:00Z")!
        XCTAssertEqual(CivilDay(date: instant, zone: TimeZone(identifier: "America/New_York")!).text, "2026-03-07")
        XCTAssertEqual(CivilDay(date: instant, zone: TimeZone(identifier: "Asia/Shanghai")!).text, "2026-03-08")
        XCTAssertEqual(try CivilDay("2026-03-07").distance(to: CivilDay("2026-03-09")), 2)
    }
    func testStorageRejectsDuplicatesFutureAndInvalidDates() throws {
        let event = FrameEvent(title: "test", date: "2026-12-29")
        var archive = Archive(); archive.events = [event]
        let encoded = try JSONEncoder().encode(archive)
        XCTAssertEqual(try LocalFiles.decode(encoded), archive)
        archive.events.append(event)
        XCTAssertThrowsError(try archive.validate())
        archive.events = [event]; archive.schemaVersion = 2
        XCTAssertThrowsError(try archive.validate())
        archive.schemaVersion = 1; archive.events[0].date = "2026-02-30"
        XCTAssertThrowsError(try archive.validate())
        XCTAssertThrowsError(try LocalFiles.decode(Data("not JSON".utf8)))
    }
    func testAtomicSaveBackupAndFutureFileProtection() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let path = folder.appendingPathComponent("framedate-v1.json")
        var first = Archive(); first.events = [FrameEvent(title: "first", date: "2026-12-29")]
        try LocalFiles.write(first, to: path)
        XCTAssertEqual(try LocalFiles.read(from: path), first)
        var second = first; second.events[0].title = "second"
        try LocalFiles.write(second, to: path)
        XCTAssertEqual(try LocalFiles.read(from: path.appendingPathExtension("backup")), first)
        var future = second; future.schemaVersion = 999
        let futureBytes = try JSONEncoder().encode(future)
        try futureBytes.write(to: path)
        XCTAssertThrowsError(try LocalFiles.write(first, to: path))
        XCTAssertEqual(try Data(contentsOf: path), futureBytes)
        let corrupt = Data("corrupt".utf8); try corrupt.write(to: path)
        XCTAssertThrowsError(try LocalFiles.write(first, to: path))
        XCTAssertEqual(try Data(contentsOf: path), corrupt)
    }
    func testCatalogPrioritiesAndFloorMod() throws {
        func card(_ id: String, _ tag: String) -> DailyCard { DailyCard(id: id, tag: tag, art: 0, zh: "文字", en: "Text", by: "日帧", layout: "sky", seal: "看云") }
        let day = try CivilDay("1969-12-31")
        let catalog = Catalog(version: 1, days: ["CN": [day.text: CalendarFact(name: "节日", kind: "holiday", tag: "national")]], cards: [card("one", "everyday"), card("two", "everyday"), card("holiday", "national"), card("mood", "calm"), card("anniversary", "anniversary")], picks: [:])
        var a = Archive()
        a.preferences.region = "CN"
        XCTAssertEqual(catalog.choose(day: day, archive: a).id, "holiday")
        a.preferences.region = "US"
        XCTAssertEqual(catalog.choose(day: day, archive: a).id, "two")
        a.preferences.mood = "calm"
        XCTAssertEqual(catalog.choose(day: day, archive: a).id, "mood")
        a.events = [FrameEvent(title: "date", date: day.text)]
        XCTAssertEqual(catalog.choose(day: day, archive: a).id, "anniversary")
    }
}
