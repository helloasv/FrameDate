import SwiftUI
import UniformTypeIdentifiers

struct BackupDocument: FileDocument {
    static let readableContentTypes = [UTType.json]
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct SettingsView: View {
    @EnvironmentObject private var store: EventStore
    @State private var exporting = false
    @State private var importing = false
    @State private var deleting = false
    @State private var confirmImport = false
    @State private var importBytes: Data?
    @State private var document = BackupDocument(data: Data())
    @State private var refreshing = false
    @State private var weatherCity = "北京"
    @State private var loadingWeather = false
    @State private var requestedWeatherCity: String?
    @State private var confirmWeather = false
    private var english: Bool { store.archive.preferences.language == "en" }
    private func copy(_ zh: String, _ en: String) -> String { english ? en : zh }
    private func preference<T>(_ path: WritableKeyPath<Preferences, T>) -> Binding<T> {
        Binding(get: { store.archive.preferences[keyPath: path] }, set: { v in var p = store.archive.preferences; p[keyPath: path] = v; store.preferences(p) })
    }
    var body: some View {
        Form {
            Section("日期与日历") {
                Picker("时区", selection: preference(\.timeZone)) {
                    Text("跟随设备").tag("device")
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0).tag($0) }
                }
                Picker("日历地区", selection: preference(\.region)) {
                    Text("自动 · 按时区").tag("auto"); Text("不显示地区日历").tag("none")
                    ForEach(Array(Set(store.catalog.days.keys).union(Preferences.validRegion(store.archive.preferences.region) && !["auto", "none"].contains(store.archive.preferences.region) ? [store.archive.preferences.region] : [])).sorted(), id: \.self) { code in Text(Catalog.regionName(code)).tag(code) }
                }
                Text(store.catalog.region(for: store.archive.preferences).map { "当前地区：\(Catalog.regionName($0))" } ?? "当前未匹配地区，不套用其他地区的假日").font(.caption).foregroundStyle(.secondary)
                Picker("日签语言", selection: preference(\.language)) { Text("原文 + 中文").tag("zh"); Text("English").tag("en") }
                Text("日期按所选时区的公历日计算，不将一天视为固定 24 小时。周年包含当天，闰日可单独设置。").font(.caption).foregroundStyle(.secondary)
            }
            Section("今天的自己 · 可选") {
                Picker("心情", selection: preference(\.mood)) { Text("不指定").tag(""); Text("想静一静").tag("calm"); Text("想打起精神").tag("energy") }
                Picker("天气", selection: preference(\.weather)) { Text("不指定").tag(""); Text("雨天").tag("rain"); Text("晴天").tag("sun") }
                Picker("明天想要", selection: Binding(get: {
                    let tomorrow = try? store.today.adding(1).text
                    return store.archive.intention?.date == tomorrow ? store.archive.intention?.tag ?? "" : ""
                }, set: { tag in
                    var a = store.archive
                    a.intention = tag.isEmpty ? nil : TomorrowIntention(date: (try? store.today.adding(1).text) ?? store.today.text, tag: tag)
                    store.commit(a)
                })) { Text("不指定").tag(""); Text("安静一点").tag("calm"); Text("更有精神").tag("energy") }
                Text("手动选择仅用于本机日签搭配。明天的心愿只绑定到具体日期，不会长期覆盖心情。").font(.caption).foregroundStyle(.secondary)
                Picker("可选天气城市", selection: $weatherCity) { ForEach(["北京", "上海", "伦敦", "纽约"], id: \.self) { Text($0) } }
                Button(loadingWeather ? copy("获取中…", "Loading…") : copy("获取城市今明天气", "Get city forecast")) {
                    requestedWeatherCity = weatherCity
                    confirmWeather = true
                }.disabled(loadingWeather)
                if let forecast = store.archive.weatherForecast { Text("缓存城市：\(forecast.city)，日期：\(forecast.tags.keys.sorted().joined(separator: "、"))").font(.caption) }
                Text(copy("每次请求前都会确认。Open-Meteo 可见网络 IP 和所选城市的固定坐标；不使用 GPS、不发送个人日期。预报仅匹配对应日期，手动选择优先。Weather data by Open-Meteo.com · CC BY 4.0。免费 API 限非商业使用。", "Each request requires confirmation. Open-Meteo receives your IP address and the selected city's fixed coordinates; no GPS or personal event dates are sent. Forecasts apply only to matching dates; manual weather takes priority. Weather data by Open-Meteo.com · CC BY 4.0. The free API is restricted to non-commercial use.")).font(.caption).foregroundStyle(.secondary)
            }
            Section(copy("隐私与提醒", "Privacy & reminders")) {
                Toggle(copy("隐藏照片与具体标题", "Hide photos & specific titles"), isOn: preference(\.privacy))
                Toggle(copy("中号小组件展示事件照片", "Show event photos in medium widget"), isOn: Binding(get: { store.archive.preferences.widgetPhoto ?? false }, set: { v in var p = store.archive.preferences; p.widgetPhoto = v; store.preferences(p) }))
                Button(copy("请求通知许可并重排提醒", "Request notifications & reschedule")) { Task { await store.synchronizeReminders(request: true) } }
                Text(store.reminderStatus).font(.caption).foregroundStyle(.secondary)
                Text(copy("小组件只读，系统决定刷新时机。每次打开应用会重新同步日历与提醒。已投递通知和旧组件快照可能仍有旧内容。", "Widgets are read-only; the system controls refresh timing. Opening the app resynchronizes the calendar and reminders. Delivered notifications and older widget snapshots may retain previous content.")).font(.caption).foregroundStyle(.secondary)
            }
            Section("资料更新") {
                Button(refreshing ? "更新中…" : "手动更新日历与日签") { refreshing = true; Task { await store.refreshCatalog(); refreshing = false } }.disabled(refreshing)
                Text(copy("点击才从 GitHub 下载不超过 1 MB 的公开 JSON。GitHub/CDN 可见 IP、请求路径与网络元数据；不发送事件、照片或心情。仅更新文字与配对，不执行远程代码；失败保留有效缓存。", "Only tapping Update downloads public JSON (up to 1 MB) from GitHub. GitHub/CDN can see your IP address, request path and network metadata; events, photos and moods are not sent. Updates contain text and pairings, not executable code. Failure preserves the valid cache.")).font(.caption).foregroundStyle(.secondary)
            }
            Section(copy("本地数据与恢复", "Local data & recovery")) {
                Button(copy("导出 JSON 备份", "Export JSON backup")) {
                    do { document = BackupDocument(data: try store.exported()); exporting = true }
                    catch { store.message = error.localizedDescription }
                }
                Button(copy("导入 JSON 备份", "Import JSON backup")) { importing = true }
                Button(copy("删除全部日子", "Delete all events"), role: .destructive) { deleting = true }
                Text(copy("无账号、广告或分析服务。导出包含照片且没有额外密码加密。数据可能随 Apple 系统备份迁移；导入会替换当前记录并保留导入前文件。删除全部日子保留偏好、心情、明日心愿、天气缓存和公共日签；外部备份须另行删除。", "No account, ads or analytics. Exports include photos without additional password encryption. Data may migrate through Apple system backups; import replaces records and retains a pre-import file. Delete all events retains preferences, moods, tomorrow's intention, weather cache and public daily cards. External backups require separate deletion.")).font(.caption).foregroundStyle(.secondary)
                if store.blocked { Text("读取失败：已禁止自动写入，可先导出原文件。导入有效备份后恢复使用。").font(.caption).foregroundStyle(.red) }
            }
            Section(copy("关于日帧", "About FrameDate")) {
                NavigationLink(copy("隐私、支持与来源", "Privacy, support & credits")) { PrivacyView() }
                Text("FrameDate \(AppVersion.display) · iOS 17+").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle(copy("设置", "Settings"))
            .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "FrameDate-backup") { result in if case .failure(let error) = result { store.message = error.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get(); let scoped = url.startAccessingSecurityScopedResource(); defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url); _ = try LocalFiles.decode(bytes)
                    importBytes = bytes; confirmImport = true
                } catch { store.message = error.localizedDescription }
            }
            .confirmationDialog(copy("替换当前所有日子与设置？", "Replace all current events and settings?"), isPresented: $confirmImport) { Button(copy("导入并替换", "Import & replace"), role: .destructive) { if let importBytes { store.imported(importBytes) }; importBytes = nil }; Button(copy("取消", "Cancel"), role: .cancel) { importBytes = nil } }
            .confirmationDialog(copy("删除所有日子、照片及应用内历史备份？保留偏好、心情、明日心愿、天气与公共资料。外部备份须另行清理。请先导出需要保留的文件。", "Delete all events, photos and app history backups? Preferences, moods, tomorrow's intention, weather and public content remain. Clear external backups separately. Export anything you need first."), isPresented: $deleting, titleVisibility: .visible) { Button(copy("删除全部日子", "Delete all events"), role: .destructive) { store.eraseEvents() } }
            .confirmationDialog(copy("向 Open-Meteo 请求天气？", "Request weather from Open-Meteo?"), isPresented: $confirmWeather, titleVisibility: .visible) {
                Button(copy("同意并获取", "Agree & fetch")) {
                    guard let city = requestedWeatherCity else { return }
                    requestedWeatherCity = nil
                    loadingWeather = true
                    Task { await store.refreshWeather(city: city); loadingWeather = false }
                }
                Button(copy("取消", "Cancel"), role: .cancel) { requestedWeatherCity = nil }
            } message: {
                Text(copy("将发送所选城市（\(requestedWeatherCity ?? weatherCity)）的固定经纬度。Open-Meteo 可见你的网络 IP 并按其政策处理请求日志，服务可能在境外处理。不使用 GPS，不上传事件或照片。取消后仍可手动选择天气。", "The fixed latitude and longitude of \(requestedWeatherCity ?? weatherCity) will be sent. Open-Meteo can see your IP address and handles request logs under its policy; processing may occur abroad. No GPS, events or photos are sent. You can cancel and choose weather manually."))
            }
    }
}
