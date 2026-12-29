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
                Button(loadingWeather ? "获取中…" : "获取城市今明天气") { loadingWeather = true; Task { await store.refreshWeather(city: weatherCity); loadingWeather = false } }.disabled(loadingWeather)
                if let forecast = store.archive.weatherForecast { Text("缓存城市：\(forecast.city)，日期：\(forecast.tags.keys.sorted().joined(separator: "、"))").font(.caption) }
                Text("仅在你点击时向 Open-Meteo 发送所选城市坐标，对方可见网络 IP；不使用 GPS、不发送个人日期。仅匹配预报日期，手动选择优先。Weather data by Open-Meteo.com · CC BY 4.0 · 非商业预览。").font(.caption).foregroundStyle(.secondary)
            }
            Section("隐私与提醒") {
                Toggle("隐藏照片与具体标题", isOn: preference(\.privacy))
                Toggle("中号小组件展示事件照片", isOn: Binding(get: { store.archive.preferences.widgetPhoto ?? false }, set: { v in var p = store.archive.preferences; p.widgetPhoto = v; store.preferences(p) }))
                Button("请求通知许可并重排提醒") { Task { await store.synchronizeReminders(request: true) } }
                Text(store.reminderStatus).font(.caption).foregroundStyle(.secondary)
                Text("小组件只读，系统决定刷新时机。每次打开应用会重新同步日历与提醒。").font(.caption).foregroundStyle(.secondary)
            }
            Section("资料更新") {
                Button(refreshing ? "更新中…" : "手动更新日历与日签") { refreshing = true; Task { await store.refreshCatalog(); refreshing = false } }.disabled(refreshing)
                Text("从公开 GitHub 下载不超过 1 MB 的 JSON。仅更新文字与配对，不执行远程代码；失败保留有效缓存。离线也能使用随附内容。").font(.caption).foregroundStyle(.secondary)
            }
            Section("本地数据与恢复") {
                Button("导出 JSON 备份") {
                    do { document = BackupDocument(data: try store.exported()); exporting = true }
                    catch { store.message = error.localizedDescription }
                }
                Button("导入 JSON 备份") { importing = true }
                Button("删除全部日子", role: .destructive) { deleting = true }
                Text("无账号、广告或分析服务。照片包含在导出文件中，请妥善保管。数据可能随 Apple 系统备份迁移；导入会替换当前记录，自动保留导入前文件。").font(.caption).foregroundStyle(.secondary)
                if store.blocked { Text("读取失败：已禁止自动写入，可先导出原文件。导入有效备份后恢复使用。").font(.caption).foregroundStyle(.red) }
            }
            Section { Text("日帧 0.1.0 (1) · iOS 17+\n本地原生预览，尚未验证商店发行与真机通知。").font(.caption).foregroundStyle(.secondary) }
        }.navigationTitle("设置")
            .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "FrameDate-backup") { result in if case .failure(let error) = result { store.message = error.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get(); let scoped = url.startAccessingSecurityScopedResource(); defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url); _ = try LocalFiles.decode(bytes)
                    importBytes = bytes; confirmImport = true
                } catch { store.message = error.localizedDescription }
            }
            .confirmationDialog("替换当前所有日子与设置？", isPresented: $confirmImport) { Button("导入并替换", role: .destructive) { if let importBytes { store.imported(importBytes) }; importBytes = nil }; Button("取消", role: .cancel) { importBytes = nil } }
            .confirmationDialog("删除所有日子、照片及应用内历史备份？请先导出需要保留的文件。", isPresented: $deleting) { Button("删除全部日子", role: .destructive) { store.eraseEvents() } }
    }
}
