import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry {
    let date: Date
    let archive: Archive
    let catalog: Catalog
    let unavailable: Bool
    var day: CivilDay { CivilDay(date: date, zone: archive.preferences.zone) }
    var event: FrameEvent? { archive.events.sorted { a, b in
        if a.pinned != b.pinned { return a.pinned }
        return abs((try? a.describe(today: day).days) ?? 0) < abs((try? b.describe(today: day).days) ?? 0)
    }.first }
}
struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: Date(), archive: Archive(), catalog: Catalog.load(), unavailable: false) }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(entry(at: Date())) }
    private func entry(at date: Date) -> DayEntry {
        do { return DayEntry(date: date, archive: try LocalFiles.read(), catalog: Catalog.load(), unavailable: false) }
        catch { return DayEntry(date: date, archive: Archive(), catalog: Catalog.load(), unavailable: true) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let first = entry(at: Date())
        var c = Calendar(identifier: .gregorian); c.timeZone = first.archive.preferences.zone
        let start = c.startOfDay(for: first.date)
        var entries = [first]
        for day in 1...8 {
            if let date = c.date(byAdding: .day, value: day, to: start) {
                entries.append(DayEntry(date: date, archive: first.archive, catalog: first.catalog, unavailable: first.unavailable))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct FrameWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DayEntry
    var body: some View {
        HStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 7) {
                Text("日帧 · \(entry.day.text)").font(.caption2).foregroundStyle(.secondary)
                if let event = entry.event {
                    Text(entry.archive.preferences.privacy ? "私人日子" : event.title).font(.headline).lineLimit(2)
                    let days = (try? event.describe(today: entry.day).days) ?? 0
                    Text(days == 0 ? "今天" : "\(abs(days))").font(.system(size: family == .systemSmall ? 37 : 44, weight: .light, design: .monospaced)).minimumScaleFactor(0.6)
                    Text(days == 0 ? "就是这个日子" : days > 0 ? "天后见" : "天已过去").font(.caption).foregroundStyle(.secondary)
                } else {
                    Image(systemName: entry.unavailable ? "lock" : "calendar.badge.plus").font(.largeTitle)
                    Text(entry.unavailable ? "请打开日帧检查数据" : "打开日帧，添加日子").font(.caption)
                }
                Spacer(minLength: 0)
                Text(entry.date, style: .time).font(.system(size: 9)).foregroundStyle(.tertiary)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if family == .systemMedium {
                if entry.archive.preferences.privacy {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary).frame(maxWidth: .infinity)
                } else {
                    let card = entry.catalog.choose(day: entry.day, archive: entry.archive)
                    VStack(alignment: .leading, spacing: 5) {
                        if let event = entry.event, let days = try? event.describe(today: entry.day).days, days == 0 || days == 1 || entry.archive.preferences.widgetPhoto == true {
                            if event.category != "工作", let bytes = event.photo, let photo = UIImage(data: bytes) { Image(uiImage: photo).resizable().scaledToFill().frame(height: 86).clipped().clipShape(RoundedRectangle(cornerRadius: 8)) }
                            Text(event.title).font(.headline).lineLimit(2)
                            Text(event.date).font(.caption.monospaced()).foregroundStyle(.secondary)
                        } else {
                            if let image = Artwork.image(card.art) { Image(uiImage: image).resizable().aspectRatio(1.5, contentMode: .fit).frame(maxHeight: 78) }
                            Text(card.text(entry.archive.preferences.language)).font(.system(size: 12, design: .serif)).lineLimit(3)
                            if entry.archive.preferences.language == "zh", let original = card.distinctOriginal {
                                Text(original).font(.system(size: 10, design: .serif)).italic().lineLimit(2)
                                    .environment(\.layoutDirection, card.originalIsRTL ? .rightToLeft : .leftToRight)
                            }
                            Text(card.by).font(.system(size: 8)).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }.frame(maxWidth: .infinity)
                }
            }
        }.containerBackground(Color(red: 0.91, green: 0.925, blue: 0.94), for: .widget)
            .widgetURL(entry.event.map { URL(string: "framedate://event/\($0.id.uuidString)")! } ?? URL(string: "framedate://home")!)
    }
}

@main struct FrameDateWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FrameDateDay", provider: DayProvider()) { entry in FrameWidgetView(entry: entry) }
            .configurationDisplayName("日帧 · 日子与日签")
            .description("按天计数，小号专注日期，中号同时呈现小毛图文。隐私设置随应用同步。")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
