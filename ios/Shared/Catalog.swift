import Foundation
import UIKit
import ImageIO

struct CalendarFact: Codable { let name: String; let kind: String; let tag: String }
struct DailyInk: Codable {
    let glyphs: [[Int]]
    let stamp: [Int]
    let art: [Int]
    var credit: [Int]? = nil

    func isValid(for text: String) -> Bool {
        guard glyphs.count == text.filter({ $0 != "\n" }).count,
              !glyphs.isEmpty, stamp.count == 2, art.count == 3,
              (28...972).contains(stamp[0]), (54...1486).contains(stamp[1]),
              (600...1300).contains(art[2]), (350...650).contains(art[0]),
              art[1] >= 0, art[1] <= 1540,
              Double(art[1]) + Double(art[2]) / 1.5 <= 1600
        else { return false }
        for glyph in glyphs {
            guard glyph.count == 4, (1...1000).contains(glyph[2]),
                  (0...1).contains(glyph[3]),
                  (0...1000).contains(glyph[0]), (0...1540).contains(glyph[1]),
                  glyph[0] * 2 >= glyph[2], glyph[0] * 2 + glyph[2] <= 2000,
                  Double(glyph[1]) - Double(glyph[2]) * 0.7 >= 0,
                  Double(glyph[1]) + Double(glyph[2]) * 0.7 <= 1540
            else { return false }
        }
        if let credit {
            guard credit.count == 2, (0...999).contains(credit[0]), (22...1518).contains(credit[1]) else { return false }
        }
        return true
    }
}
struct DailyCard: Codable, Identifiable {
    let id: String
    let tag: String
    let art: Int
    let zh: String
    let en: String
    let by: String
    let layout: String
    let seal: String
    var original: String? = nil
    var lang: String? = nil
    var aside: String? = nil
    var source: String? = nil
    var ink: DailyInk? = nil
    var validInk: DailyInk? { ink.flatMap { $0.isValid(for: zh) ? $0 : nil } }
    enum CodingKeys: String, CodingKey { case id, tag, art, zh, en, by, layout, seal, original, lang, aside, source, ink }
    var distinctOriginal: String? {
        guard let value = original?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty,
              value != zh.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        return value
    }
    var originalIsRTL: Bool { ["ar", "fa", "he", "ur", "ps"].contains((lang ?? "").split(separator: "-").first.map(String.init) ?? "") }
    func text(_ language: String) -> String { language == "en" ? en : zh }
}
extension DailyCard {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        tag = try c.decode(String.self, forKey: .tag)
        art = try c.decode(Int.self, forKey: .art)
        zh = try c.decode(String.self, forKey: .zh)
        en = try c.decode(String.self, forKey: .en)
        by = try c.decode(String.self, forKey: .by)
        layout = try c.decode(String.self, forKey: .layout)
        seal = try c.decode(String.self, forKey: .seal)
        original = try c.decodeIfPresent(String.self, forKey: .original)
        lang = try c.decodeIfPresent(String.self, forKey: .lang)
        aside = try c.decodeIfPresent(String.self, forKey: .aside)
        source = try c.decodeIfPresent(String.self, forKey: .source)
        ink = try? c.decodeIfPresent(DailyInk.self, forKey: .ink)
    }
}
struct Catalog: Codable {
    let version: Int
    let days: [String: [String: CalendarFact]]
    let cards: [DailyCard]
    let picks: [String: String]
    var zones: [String: String]? = nil
    var sources: [String: String]? = nil
    var edition: String? = nil

    private static func editionParts(_ edition: String) -> [String]? {
        let parts = edition.split(separator: ".", omittingEmptySubsequences: false)
        guard !edition.isEmpty, parts.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy({ (48...57).contains($0) }) }) else { return nil }
        return parts.map { part in
            let digits = part.drop(while: { $0 == "0" })
            return digits.isEmpty ? "0" : String(digits)
        }
    }

    /// Natural numeric comparison, without integer overflow; omitted trailing parts are zero.
    static func compareEditions(_ lhs: String, _ rhs: String) -> ComparisonResult? {
        guard let left = editionParts(lhs), let right = editionParts(rhs) else { return nil }
        for index in 0..<max(left.count, right.count) {
            let a = index < left.count ? left[index] : "0"
            let b = index < right.count ? right[index] : "0"
            if a.count != b.count { return a.count < b.count ? .orderedAscending : .orderedDescending }
            if a != b { return a < b ? .orderedAscending : .orderedDescending }
        }
        return .orderedSame
    }

    func isNewer(than other: Catalog) -> Bool {
        guard let edition else { return false }
        guard let previous = other.edition else { return Self.editionParts(edition) != nil }
        return Self.compareEditions(edition, previous) == .orderedDescending
    }

    static func preferred(bundledData: Data?, cachedData: Data?) -> Catalog? {
        let bundled = bundledData.flatMap { try? validated($0) }
        let cached = cachedData.flatMap { try? validated($0) }
        guard let bundled else { return cached }
        guard let cached, cached.isNewer(than: bundled) else { return bundled }
        return cached
    }

    func sourceURL(for card: DailyCard) -> URL? {
        guard let key = card.source, let raw = sources?[key],
              let url = URL(string: raw), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil
        else { return nil }
        return url
    }

    static func validated(_ data: Data) throws -> Catalog {
        guard data.count <= 1_048_576 else { throw StorageError.invalid }
        let value = try JSONDecoder().decode(Catalog.self, from: data)
        if let edition = value.edition, editionParts(edition) == nil { throw StorageError.invalid }
        guard value.version == 1, !value.cards.isEmpty,
              Set(value.cards.map(\.id)).count == value.cards.count,
              value.cards.contains(where: { $0.tag == "everyday" }),
              value.cards.allSatisfy({ (0...7).contains($0.art) && ["vertical", "bottom", "sky"].contains($0.layout) && !$0.zh.isEmpty && !$0.en.isEmpty && !$0.by.isEmpty }) else { throw StorageError.invalid }
        for region in value.days.keys {
            guard Preferences.validRegion(region), region != "auto", region != "none" else { throw StorageError.invalid }
            for (date, fact) in value.days[region] ?? [:] {
                _ = try CivilDay(date)
                guard !fact.name.isEmpty, ["holiday", "workday", "festival", "exam", "term"].contains(fact.kind) else { throw StorageError.invalid }
            }
        }
        if let zones = value.zones { guard zones.values.allSatisfy({ $0.utf8.count == 2 && Preferences.validRegion($0) }) else { throw StorageError.invalid } }
        for (date, id) in value.picks {
            _ = try CivilDay(date)
            guard value.cards.contains(where: { $0.id == id }) else { throw StorageError.invalid }
        }
        return value
    }
    static var cacheURL: URL? { try? LocalFiles.url().deletingLastPathComponent().appendingPathComponent("catalog.json") }
    static func load() -> Catalog {
        let cached = cacheURL.flatMap { try? Data(contentsOf: $0) }
        let bundled = Bundle.main.url(forResource: "catalog", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        if let value = preferred(bundledData: bundled, cachedData: cached) { return value }
        return Catalog(version: 1, days: [:], cards: [DailyCard(id: "fallback", tag: "everyday", art: 0, zh: "行到水穷处，\n坐看云起时。", en: "Where the water ends,\nI sit and watch clouds rise.", by: "王维 ·《终南别业》/ 日帧译", layout: "vertical", seal: "看云")], picks: [:])
    }
    func fact(day: CivilDay, region: String) -> CalendarFact? { days[region]?[day.text] }
    func region(for preferences: Preferences, deviceRegion: String? = Locale.current.region?.identifier) -> String? {
        if preferences.region == "none" { return nil }
        if preferences.region != "auto" { return preferences.region }
        if let code = zones?[preferences.zone.identifier] { return code }
        return preferences.timeZone == "device" ? deviceRegion : nil
    }
    func fact(day: CivilDay, preferences: Preferences) -> CalendarFact? {
        guard let region = region(for: preferences) else { return nil }
        return fact(day: day, region: region)
    }
    static func regionName(_ code: String) -> String {
        if code == "GB" { return "英格兰与威尔士" }
        if code == "US" { return "美国联邦" }
        return Locale.current.localizedString(forRegionCode: code) ?? code
    }
    func choose(day: CivilDay, archive: Archive) -> DailyCard {
        let p = archive.preferences
        var tags: [String] = []
        if let fact = fact(day: day, preferences: p) { tags.append(fact.tag) }
        if archive.events.contains(where: { (try? $0.describe(today: day).days) == 0 }) { tags.append("anniversary") }
        if let tomorrow = try? day.adding(1), fact(day: tomorrow, preferences: p)?.kind == "exam" { tags.append("exam-eve") }
        if let intention = archive.intention, intention.date == day.text { tags.append(intention.tag) }
        else if !p.mood.isEmpty { tags.append(p.mood) }
        if !p.weather.isEmpty { tags.append(p.weather) }
        else if let weather = archive.weatherForecast?.tags[day.text] { tags.append(weather) }
        for tag in tags {
            let options = cards.filter { $0.tag == tag }
            if !options.isEmpty { return options[index(day: day, count: options.count)] }
        }
        if let id = picks[day.text], let card = cards.first(where: { $0.id == id }) { return card }
        let options = cards.filter { $0.tag == "everyday" }
        return options[index(day: day, count: options.count)]
    }
    private func index(day: CivilDay, count: Int) -> Int {
        let epoch = try! CivilDay("1970-01-01")
        let value = epoch.distance(to: day)
        return ((value % count) + count) % count
    }
}

enum Artwork {
    private static let cache: NSCache<NSNumber, UIImage> = {
        let images = NSCache<NSNumber, UIImage>()
        images.countLimit = 4
        images.totalCostLimit = 5 * 1024 * 1024
        return images
    }()

    static func image(_ index: Int, compact: Bool = false) -> UIImage? {
        guard (0...7).contains(index) else { return nil }
        let key = NSNumber(value: index + (compact ? 8 : 0))
        if let hit = cache.object(forKey: key) { return hit }
        guard let url = Bundle.main.url(forResource: index < 4 ? "poetry" : "season", withExtension: "webp"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: compact ? 1024 : 1536,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let full = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            ?? CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let tile = index % 4
        let width = full.width / 2, height = full.height / 2
        let rect = CGRect(x: tile % 2 * width, y: tile / 2 * height, width: width, height: height)
        guard let original = full.cropping(to: rect) else { return nil }
        let result = WatercolorPaper.separate(original) ?? UIImage(cgImage: original)
        cache.setObject(result, forKey: key, cost: width * height * 4)
        return result
    }
}
