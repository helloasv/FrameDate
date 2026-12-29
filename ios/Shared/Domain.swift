import Foundation

enum DayError: Error { case invalidDate }

/// Civil dates deliberately never encode a UTC timestamp.
struct CivilDay: Codable, Hashable, Comparable {
    let year: Int
    let month: Int
    let day: Int
    init(_ text: String) throws {
        let bytes = Array(text.utf8)
        guard bytes.count == 10, bytes.enumerated().allSatisfy({ i, b in (i == 4 || i == 7) ? b == 45 : (48...57).contains(b) }) else { throw DayError.invalidDate }
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard text.count == 10, parts.count == 3, parts[0].count == 4,
              parts[1].count == 2, parts[2].count == 2,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...9999).contains(y), (1...12).contains(m), (1...31).contains(d) else { throw DayError.invalidDate }
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let date = c.date(from: DateComponents(year: y, month: m, day: d)),
              c.component(.year, from: date) == y, c.component(.month, from: date) == m,
              c.component(.day, from: date) == d else { throw DayError.invalidDate }
        year = y; month = m; day = d
    }
    init(date: Date, zone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian); c.timeZone = zone
        year = c.component(.year, from: date); month = c.component(.month, from: date); day = c.component(.day, from: date)
    }
    var text: String { String(format: "%04d-%02d-%02d", year, month, day) }
    var ordinalDate: Date { date(in: TimeZone(secondsFromGMT: 0)!) }
    func date(in zone: TimeZone) -> Date {
        var c = Calendar(identifier: .gregorian); c.timeZone = zone
        return c.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
    static func < (a: Self, b: Self) -> Bool { a.text < b.text }
    func distance(to other: Self) -> Int {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c.dateComponents([.day], from: ordinalDate, to: other.ordinalDate).day!
    }
    func adding(_ days: Int) throws -> Self {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 0)!
        guard let date = c.date(byAdding: .day, value: days, to: ordinalDate) else { throw DayError.invalidDate }
        return try CivilDay(CivilDay(date: date, zone: c.timeZone).text)
    }
    func anniversary(in year: Int, leap: String) throws -> CivilDay? {
        if let result = try? CivilDay(String(format: "%04d-%02d-%02d", year, month, day)) { return result }
        guard month == 2, day == 29 else { throw DayError.invalidDate }
        if leap == "skip" { return nil }
        return try CivilDay(String(format: "%04d-%@", year, leap == "mar1" ? "03-01" : "02-28"))
    }
}

struct DayDescription {
    let target: CivilDay
    let days: Int
    let elapsed: Int
    let years: Int
    var label: String { days == 0 ? "今天" : days > 0 ? "还有 \(days) 天" : "已过 \(-days) 天" }
}

struct FrameEvent: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var date: String
    var category = "纪念日"
    var annual = false
    var leap = "feb28"
    var pinned = false
    var reminder = false
    var photo: Data? = nil
    func describe(today: CivilDay) throws -> DayDescription {
        let original = try CivilDay(date)
        var target = original
        if annual {
            var y = max(today.year, original.year)
            while y <= 9999 {
                if let candidate = try original.anniversary(in: y, leap: leap), candidate >= today, candidate >= original { target = candidate; break }
                y += 1
            }
            if y > 9999 { throw DayError.invalidDate }
        }
        let boundary = try original.anniversary(in: today.year, leap: leap == "skip" ? "mar1" : leap)!
        return DayDescription(target: target, days: today.distance(to: target), elapsed: original.distance(to: today), years: max(0, today.year - original.year - (today < boundary ? 1 : 0)))
    }
}

extension FrameEvent {
    /// Use the same deterministic cover for the app and for each widget midnight.
    func precedes(_ other: FrameEvent, today: CivilDay) -> Bool {
        if pinned != other.pinned { return pinned }
        let x = abs((try? describe(today: today).days) ?? 0)
        let y = abs((try? other.describe(today: today).days) ?? 0)
        return x == y ? id.uuidString < other.id.uuidString : x < y
    }
}

struct Preferences: Codable, Equatable {
    var timeZone = "device"
    var region = "auto"
    var language = "zh"
    var privacy = false
    var mood = ""
    var weather = ""
    var widgetPhoto: Bool? = nil
    var zone: TimeZone { timeZone == "device" ? .current : TimeZone(identifier: timeZone) ?? .current }
    var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = zone; return c }
    static func validRegion(_ value: String) -> Bool { ["auto", "none"].contains(value) || (value.utf8.count == 2 && value.utf8.allSatisfy { (65...90).contains($0) }) }
}

struct Archive: Codable, Equatable {
    var schemaVersion = 1
    var events: [FrameEvent] = []
    var preferences = Preferences()
    var weatherForecast: WeatherForecast? = nil
    var intention: TomorrowIntention? = nil
    func validate() throws {
        guard schemaVersion == 1, Set(events.map(\.id)).count == events.count else { throw StorageError.unsupported }
        for e in events {
            _ = try CivilDay(e.date)
            guard !e.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  ["feb28", "mar1", "skip"].contains(e.leap) else { throw StorageError.invalid }
        }
        guard Preferences.validRegion(preferences.region), ["zh", "en"].contains(preferences.language),
              preferences.timeZone == "device" || TimeZone(identifier: preferences.timeZone) != nil else { throw StorageError.invalid }
        guard ["", "calm", "energy"].contains(preferences.mood), ["", "rain", "sun"].contains(preferences.weather) else { throw StorageError.invalid }
        if let weatherForecast {
            for (date, tag) in weatherForecast.tags { _ = try CivilDay(date); guard ["rain", "sun"].contains(tag) else { throw StorageError.invalid } }
        }
        if let intention { _ = try CivilDay(intention.date); guard ["calm", "energy"].contains(intention.tag) else { throw StorageError.invalid } }
    }
}

struct WeatherForecast: Codable, Equatable {
    var city: String
    var tags: [String: String]
}
struct TomorrowIntention: Codable, Equatable { var date: String; var tag: String }

enum StorageError: LocalizedError {
    case unsupported, invalid, noGroup
    var errorDescription: String? {
        switch self {
        case .unsupported: return "数据版本不兼容或包含重复记录，原文件已保留。"
        case .invalid: return "数据格式不正确，未替换现有记录。"
        case .noGroup: return "共享容器不可用，请检查 App Group 签名配置。"
        }
    }
}

enum LocalFiles {
    static let group = "group.io.github.helloasv.FrameDate"
    static func url() throws -> URL {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { throw StorageError.noGroup }
        return folder.appendingPathComponent("framedate-v1.json")
    }
    static func decode(_ data: Data) throws -> Archive { let a = try JSONDecoder().decode(Archive.self, from: data); try a.validate(); return a }
    static func read(from location: URL? = nil) throws -> Archive {
        let path = try location ?? url()
        guard FileManager.default.fileExists(atPath: path.path) else { return Archive() }
        return try decode(Data(contentsOf: path))
    }
    static func write(_ archive: Archive, to location: URL? = nil) throws {
        try archive.validate()
        let path = try location ?? url()
        // Never overwrite an unreadable or newer archive; recovery requires an explicit import.
        if FileManager.default.fileExists(atPath: path.path) { _ = try decode(Data(contentsOf: path)) }
        let bytes = try JSONEncoder().encode(archive)
        _ = try decode(bytes)
        if FileManager.default.fileExists(atPath: path.path) {
            try Data(contentsOf: path).write(to: path.appendingPathExtension("backup"), options: .atomic)
        }
        try bytes.write(to: path, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
