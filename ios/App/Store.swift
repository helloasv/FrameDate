import Foundation
import Combine
import UserNotifications
import WidgetKit

@MainActor final class EventStore: ObservableObject {
    @Published private(set) var archive = Archive()
    @Published var message: String?
    #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
    @Published var catalog = CaptureFixture.catalog
    #else
    @Published var catalog = Catalog.load()
    #endif
    @Published var reminderStatus = "未排程"
    @Published private(set) var blocked = false
    private var notificationGeneration = 0
    private var lastEnvironment = ""
    init() { reload() }
    func reload() {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        archive = CaptureFixture.archive; blocked = false; message = nil
        return
        #endif
        do { archive = try LocalFiles.read(); blocked = false }
        catch { blocked = true; message = error.localizedDescription }
    }
    var today: CivilDay {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return CaptureFixture.today
        #else
        return CivilDay(date: Date(), zone: archive.preferences.zone)
        #endif
    }
    func refreshEnvironment() {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return
        #endif
        let key = today.text + "|" + archive.preferences.zone.identifier + "|" + (Locale.current.region?.identifier ?? "")
        guard key != lastEnvironment else { return }
        lastEnvironment = key
        objectWillChange.send()
        WidgetCenter.shared.reloadAllTimelines()
        Task { await synchronizeReminders(request: false) }
    }
    var events: [FrameEvent] {
        let current = today
        return archive.events.sorted { $0.precedes($1, today: current) }
    }
    func commit(_ value: Archive) {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        archive = value; return
        #endif
        guard !blocked else { message = "当前数据不能安全写入，请先导出原文件并恢复有效备份。"; return }
        do { try LocalFiles.write(value); archive = value; WidgetCenter.shared.reloadAllTimelines(); Task { await synchronizeReminders(request: false) } }
        catch { message = error.localizedDescription }
    }
    func save(_ event: FrameEvent) {
        var value = archive
        if let i = value.events.firstIndex(where: { $0.id == event.id }) { value.events[i] = event }
        else { value.events.append(event) }
        commit(value)
    }
    func remove(_ id: UUID) { var a = archive; a.events.removeAll { $0.id == id }; commit(a) }
    func eraseEvents() {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        archive.events = []; return
        #endif
        guard !blocked else { message = "请先恢复有效备份，再删除记录。"; return }
        do {
            var value = archive; value.events = []
            try LocalFiles.write(value); archive = value
            let path = try LocalFiles.url()
            for item in try FileManager.default.contentsOfDirectory(at: path.deletingLastPathComponent(), includingPropertiesForKeys: nil) {
                let name = item.lastPathComponent
                if name == "framedate-v1.json.backup" || name.hasPrefix("framedate-v1.json.before-import-") { try FileManager.default.removeItem(at: item) }
            }
            WidgetCenter.shared.reloadAllTimelines()
            Task { await synchronizeReminders(request: false) }
        } catch { message = "删除过程中遇到错误，部分备份可能仍保留：\(error.localizedDescription)" }
    }
    func preferences(_ p: Preferences) { var a = archive; a.preferences = p; commit(a) }
    func imported(_ data: Data) {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        if let value = try? LocalFiles.decode(data) { archive = value }; return
        #endif
        do {
            let value = try LocalFiles.decode(data)
            // Explicit user import may repair a corrupt file, preserving its original bytes.
            let path = try LocalFiles.url()
            if FileManager.default.fileExists(atPath: path.path) {
                try Data(contentsOf: path).write(to: path.appendingPathExtension("before-import-\(UUID().uuidString)"), options: .atomic)
            }
            let bytes = try JSONEncoder().encode(value)
            try bytes.write(to: path, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            archive = value; blocked = false; WidgetCenter.shared.reloadAllTimelines()
            Task { await synchronizeReminders(request: false) }
        } catch { message = error.localizedDescription }
    }
    func exported() throws -> Data {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return try JSONEncoder().encode(archive)
        #endif
        let path = try LocalFiles.url()
        return FileManager.default.fileExists(atPath: path.path) ? try Data(contentsOf: path) : try JSONEncoder().encode(archive)
    }
    func synchronizeReminders(request: Bool) async {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        reminderStatus = "截图演示 · 提醒关闭"; return
        #endif
        notificationGeneration += 1
        let generation = notificationGeneration
        let center = UNUserNotificationCenter.current()
        if request {
            do { _ = try await center.requestAuthorization(options: [.alert, .sound, .badge]) }
            catch { message = error.localizedDescription; return }
        }
        let settings = await center.notificationSettings()
        guard generation == notificationGeneration else { return }
        center.removeAllPendingNotificationRequests()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            reminderStatus = "提醒未获授权，可在系统设置中开启"; return
        }
        let p = archive.preferences
        let now = Date()
        let candidates = archive.events.filter(\.reminder).compactMap { event -> (FrameEvent, DateComponents, Date)? in
            guard let desc = try? event.describe(today: today) else { return nil }
            var components = DateComponents()
            components.calendar = Calendar(identifier: .gregorian); components.timeZone = p.zone
            components.year = desc.target.year; components.month = desc.target.month; components.day = desc.target.day; components.hour = 9
            guard let date = components.date, date > now else { return nil }
            return (event, components, date)
        }.sorted { $0.2 < $1.2 }.prefix(60)
        var count = 0; var latest: Date?
        for (event, components, date) in candidates {
            guard generation == notificationGeneration else { return }
            let content = UNMutableNotificationContent()
            content.title = p.privacy ? "日帧提醒" : event.title
            content.body = "今天是这个日子。"; content.sound = .default
            do { try await center.add(UNNotificationRequest(identifier: event.id.uuidString, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false))); count += 1; latest = date }
            catch { message = "提醒排程失败：\(error.localizedDescription)" }
        }
        guard generation == notificationGeneration else { return }
        reminderStatus = latest.map { "已排程 \(count) 条，覆盖至 \(CivilDay(date: $0, zone: p.zone).text)；打开应用续排" } ?? "没有未来 9:00 的待提醒事件"
    }
    func refreshCatalog() async {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return
        #endif
        do {
            let url = URL(string: "https://raw.githubusercontent.com/helloasv/FrameDate/main/shared/catalog.json")!
            let (stream, response) = try await URLSession.shared.bytes(from: url)
            guard let response = response as? HTTPURLResponse, response.statusCode == 200,
                  response.expectedContentLength <= 1_048_576 else { throw StorageError.invalid }
            var bytes = Data()
            for try await byte in stream { guard bytes.count < 1_048_576 else { throw StorageError.invalid }; bytes.append(byte) }
            let value = try Catalog.validated(bytes)
            let installed = Catalog.load()
            let current = catalog.isNewer(than: installed) ? catalog : installed
            guard value.isNewer(than: current) else {
                catalog = current
                WidgetCenter.shared.reloadAllTimelines()
                message = "已保留当前日历与日签"
                return
            }
            guard let path = Catalog.cacheURL else { throw StorageError.noGroup }
            try bytes.write(to: path, options: .atomic); catalog = value
            WidgetCenter.shared.reloadAllTimelines(); message = "日历与日签已更新"
        } catch { message = "更新失败，继续使用上次有效内容：\(error.localizedDescription)" }
    }
    func refreshWeather(city: String) async {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return
        #endif
        let cities: [String: (Double, Double)] = ["北京": (39.90, 116.41), "上海": (31.23, 121.47), "伦敦": (51.51, -0.13), "纽约": (40.71, -74.01)]
        guard let point = cities[city] else { return }
        struct Response: Decodable { struct Daily: Decodable { let time: [String]; let weather_code: [Int] }; let daily: Daily }
        do {
            let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(point.0)&longitude=\(point.1)&daily=weather_code&timezone=auto&forecast_days=2")!
            let (bytes, response) = try await URLSession.shared.data(from: url)
            guard let response = response as? HTTPURLResponse, response.statusCode == 200, bytes.count <= 65536 else { throw StorageError.invalid }
            let result = try JSONDecoder().decode(Response.self, from: bytes)
            guard result.daily.time.count == result.daily.weather_code.count, result.daily.time.count <= 2 else { throw StorageError.invalid }
            var tags: [String: String] = [:]
            for (date, code) in zip(result.daily.time, result.daily.weather_code) {
                _ = try CivilDay(date)
                if code >= 51 { tags[date] = "rain" }
                else if (0...1).contains(code) { tags[date] = "sun" }
            }
            var value = archive; value.weatherForecast = WeatherForecast(city: city, tags: tags); commit(value)
            message = "已获取\(city)今明两天天气，仅用于对应日期的日签搭配。手动天气优先。"
        } catch { message = "天气获取失败，可继续手动选择。\(error.localizedDescription)" }
    }
}
