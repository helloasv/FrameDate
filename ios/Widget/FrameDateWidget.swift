import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry {
    let date: Date
    let archive: Archive
    let catalog: Catalog
    let unavailable: Bool
    var day: CivilDay {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return CaptureFixture.today
        #else
        return CivilDay(date: date, zone: archive.preferences.zone)
        #endif
    }
    var event: FrameEvent? {
        let current = day
        return archive.events.min { $0.precedes($1, today: current) }
    }
}
struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        return entry(at: CaptureFixture.date)
        #else
        return DayEntry(date: Date(), archive: Archive(), catalog: Catalog.load(), unavailable: false)
        #endif
    }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(entry(at: Date())) }
    private func entry(at date: Date) -> DayEntry {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        // WidgetKit needs an active entry now, even when the illustrated day is in the future.
        return DayEntry(date: date, archive: CaptureFixture.archive, catalog: CaptureFixture.catalog, unavailable: false)
        #else
        do { return DayEntry(date: date, archive: try LocalFiles.read(), catalog: Catalog.load(), unavailable: false) }
        catch { return DayEntry(date: date, archive: Archive(), catalog: Catalog.load(), unavailable: true) }
        #endif
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let first = entry(at: Date())
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        completion(Timeline(entries: [first], policy: .never))
        #else
        var c = Calendar(identifier: .gregorian); c.timeZone = first.archive.preferences.zone
        let start = c.startOfDay(for: first.date)
        var entries = [first]
        for day in 1...8 {
            if let date = c.date(byAdding: .day, value: day, to: start) {
                entries.append(DayEntry(date: date, archive: first.archive, catalog: first.catalog, unavailable: first.unavailable))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
        #endif
    }
}

struct FrameWidgetView: View {
    @Environment(\.widgetFamily) private var widgetFamily
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    let entry: DayEntry
    #if FRAMEDATE_HOST
    var previewFamily: WidgetFamily? = nil
    private var family: WidgetFamily { previewFamily ?? widgetFamily }
    #else
    private var family: WidgetFamily { widgetFamily }
    #endif
    private var dark: Bool { scheme == .dark }
    private var surface: Color {
        dark ? Color(red: 0.13, green: 0.15, blue: 0.18) : Color(red: 0.91, green: 0.925, blue: 0.94)
    }
    private var ink: Color {
        dark ? Color(red: 0.96, green: 0.97, blue: 0.98) : Color(red: 0.095, green: 0.12, blue: 0.15)
    }
    private var muted: Color { ink.opacity(dark ? 0.77 : 0.68) }
    private var cinnabar: Color { dark ? Color(red: 1, green: 0.57, blue: 0.38) : Color(red: 0.77, green: 0.25, blue: 0.12) }
    private var privacy: Bool { entry.archive.preferences.privacy }

    var body: some View {
        let event = entry.event
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let medium = family == .systemMedium
            let left = medium ? floor(w * (typeSize.isAccessibilitySize ? 0.49 : 0.426)) : w
            HStack(alignment: .center, spacing: 8) {
                if let event {
                    let days = (try? event.describe(today: entry.day).days) ?? 0
                    countdown(event, days: days, height: h)
                        .frame(width: left, height: h, alignment: .leading)
                    if medium {
                        if privacy {
                            Image(systemName: "lock.fill").font(.title).foregroundStyle(muted)
                                .frame(maxWidth: .infinity).accessibilityLabel("隐私模式")
                        } else if days == 0 || days == 1 || entry.archive.preferences.widgetPhoto == true {
                            eventFace(event, days: days, height: h)
                                .frame(maxWidth: .infinity)
                        } else {
                            illustratedDay(width: max(1, w - left - 8), height: h)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 9) {
                        Image(systemName: entry.unavailable ? "lock" : "calendar.badge.plus")
                            .font(.title2).foregroundStyle(cinnabar)
                        Text(entry.unavailable ? "请打开日帧检查数据" : "打开日帧，添加日子")
                            .font(.subheadline.weight(.medium)).minimumScaleFactor(0.78)
                    }.frame(width: left, alignment: .leading)
                    if medium && !entry.unavailable && !privacy {
                        illustratedDay(width: max(1, w - left - 8), height: h)
                    }
                }
            }.frame(width: w, height: h, alignment: .leading)
        }
        .foregroundStyle(ink)
        #if FRAMEDATE_HOST && FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        .background(surface)
        #else
        .containerBackground(surface, for: .widget)
        .widgetURL(event.map { URL(string: "framedate://event/\($0.id.uuidString)")! } ?? URL(string: "framedate://home")!)
        #endif
    }

    private func countdown(_ event: FrameEvent, days: Int, height: CGFloat) -> some View {
        let title = privacy ? "私人日子" : event.title
        let date = entry.day
        let dayLabel = "\(date.month)月\(date.day)日"
        let size = min(54, height * 0.39)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Capsule().fill(cinnabar).frame(width: 11, height: 3).widgetAccentable()
                Text(dayLabel).font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit().foregroundStyle(muted)
                if privacy { Image(systemName: "lock.fill").font(.caption2).foregroundStyle(muted) }
            }
            .padding(.top, 2)
            Spacer(minLength: 3)
            Text(title).font(.system(size: typeSize.isAccessibilitySize ? 21 : 18, weight: .semibold))
                .lineLimit(2).minimumScaleFactor(0.74).allowsTightening(true)
            Spacer(minLength: 2)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(days == 0 ? "今天" : "\(abs(days))")
                    .font(.system(size: days == 0 ? size * 0.72 : size, weight: .light, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.40)
                if days != 0 {
                    Text(days > 0 ? "天后" : "天前").font(.system(size: 13, weight: .medium))
                        .foregroundStyle(muted).fixedSize()
                }
            }
            if height >= 118 && !typeSize.isAccessibilitySize {
                Spacer(minLength: 2)
                HStack(alignment: .bottom, spacing: 3) {
                    let marker = min(20, max(days, 0))
                    ForEach(0...20, id: \.self) { index in
                        Capsule().fill(index == marker ? cinnabar : ink.opacity(index % 5 == 0 ? 0.40 : 0.21))
                            .frame(width: index == marker ? 2 : 1, height: index == marker ? 10 : (index % 5 == 0 ? 8 : 4))
                    }
                }.padding(.bottom, 3).accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(dayLabel)，\(title)，\(days == 0 ? "就是今天" : (days > 0 ? "还有" : "已过") + String(abs(days)) + "天")")
    }

    @ViewBuilder private func eventFace(_ event: FrameEvent, days: Int, height: CGFloat) -> some View {
        if event.category != "工作", let data = event.photo, let image = UIImage(data: data) {
            RevealingPhoto(image: image, days: days, compact: true)
                .frame(height: height).clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
        } else {
            VStack(alignment: .trailing, spacing: 10) {
                Image(systemName: event.category == "工作" ? "briefcase" : "calendar")
                    .font(.title2).foregroundStyle(cinnabar)
                Text(event.date).font(.system(.subheadline, design: .rounded)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(event.category).font(.caption).foregroundStyle(muted)
            }.frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func illustratedDay(width: CGFloat, height: CGFloat) -> some View {
        let card = entry.catalog.choose(day: entry.day, archive: entry.archive)
        let language = entry.archive.preferences.language
        let verse = card.text(language)
        let showAuthor = card.by != "日帧"
        let artHeight = max(40, height - (showAuthor ? 49 : 38))
        return VStack(alignment: .leading, spacing: 2) {
            if let art = Artwork.image(card.art, compact: true) {
                ZStack {
                    if dark {
                        Ellipse().fill(RadialGradient(colors: [.white.opacity(0.31), .clear], center: .center,
                                                     startRadius: 0, endRadius: width * 0.47))
                    }
                    WatercolorArt(image: art)
                        .scaleEffect(1.12, anchor: .bottom)
                }.frame(width: width, height: artHeight)
            }
            Text(verse).font(.system(size: typeSize.isAccessibilitySize ? 16 : 14, weight: .medium, design: .serif))
                .lineSpacing(1).lineLimit(2).minimumScaleFactor(0.78).allowsTightening(true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if showAuthor {
                Text(card.by).font(.system(size: 10)).foregroundStyle(muted).lineLimit(1)
            }
        }.frame(width: width, height: height, alignment: .center)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(verse)，\(card.by)")
    }
}

#if !FRAMEDATE_HOST
@main struct FrameDateWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FrameDateDay", provider: DayProvider()) { entry in FrameWidgetView(entry: entry) }
            .configurationDisplayName("日帧 · 日子与日签")
            .description("按天计数，小号专注日期，中号同时呈现小毛图文。隐私设置随应用同步。")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#endif
