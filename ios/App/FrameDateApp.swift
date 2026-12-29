import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import Combine

@main struct FrameDateApp: App {
    @StateObject private var store = EventStore()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            rootView.environmentObject(store)
                .environment(\.calendar, store.archive.preferences.calendar)
                .environment(\.timeZone, store.archive.preferences.zone)
                .tint(.orange)
                .onChange(of: phase) { _, value in if value == .active { store.reload(); Task { await store.synchronizeReminders(request: false) } } }
                .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in if phase == .active { store.refreshEnvironment() } }
                .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in store.refreshEnvironment() }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in store.refreshEnvironment() }
        }
    }
    @ViewBuilder private var rootView: some View {
        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-FrameDateWidgets") {
            CaptureWidgetsView()
        } else {
            HomeView()
        }
        #else
        HomeView()
        #endif
    }
}

extension Color {
    static let surface = Color(red: 0.91, green: 0.925, blue: 0.94)
    static let ink = Color(red: 0.13, green: 0.15, blue: 0.18)
}
struct Raised: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(16).background(Color.surface, in: RoundedRectangle(cornerRadius: 23))
            .overlay(RoundedRectangle(cornerRadius: 23).stroke(.white.opacity(0.7), lineWidth: 1))
            .shadow(color: .white.opacity(0.9), radius: 5, x: -4, y: -4)
            .shadow(color: .black.opacity(0.14), radius: 6, x: 4, y: 6)
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: EventStore
    @State private var adding = false
    @State private var category = "全部"
    @State private var selected: UUID?
    @State private var path: [UUID] = []
    #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
    @State private var captureDaily = false
    @State private var captureDidNavigate = false
    #endif
    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 23) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.today.date(in: store.archive.preferences.zone), format: .dateTime.day().month(.abbreviated))
                                .environment(\.locale, Locale(identifier: "zh_Hans_CN"))
                                .font(.system(size: 26, weight: .bold))
                            Text(store.today.text).font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                        Spacer()
                        #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
                        NavigationLink(isActive: $captureDaily) { DailyView() } label: { Image(systemName: "book").padding(12) }.modifier(RaisedButton())
                        #else
                        NavigationLink { DailyView() } label: { Image(systemName: "book").padding(12) }.modifier(RaisedButton())
                        #endif
                        NavigationLink { SettingsView() } label: { Image(systemName: "ellipsis").padding(12) }.modifier(RaisedButton()).accessibilityLabel("设置")
                        Button { adding = true } label: { Image(systemName: "plus").padding(12) }.modifier(RaisedButton()).accessibilityLabel("添加日子")
                    }
                    let events = store.events
                    if let event = events.first {
                        NavigationLink { EventDetail(eventID: event.id) } label: { EventHero(event: event, today: store.today, privacy: store.archive.preferences.privacy) }.buttonStyle(.plain)
                    } else {
                        VStack(spacing: 14) {
                            Image(systemName: "calendar.badge.plus").font(.largeTitle)
                            Text("把值得记住的日子，放在这里").font(.headline)
                            Text("添加一个日期，日帧陪你期待，也替你记得。").font(.subheadline).foregroundStyle(.secondary)
                            Button("添加第一个日子") { adding = true }.buttonStyle(.borderedProminent)
                        }.frame(maxWidth: .infinity).modifier(Raised())
                    }
                    Picker("分类", selection: $category) { ForEach(["全部", "工作", "纪念日", "倒计时"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                    // The cover already links to this event. Keep all category filters complete.
                    let rows = category == "全部" ? Array(events.dropFirst()) : events.filter { $0.category == category }
                    ForEach(rows) { event in
                        NavigationLink { EventDetail(eventID: event.id) } label: { EventRow(event: event, today: store.today, privacy: store.archive.preferences.privacy) }.buttonStyle(.plain)
                    }
                    if let fact = store.catalog.fact(day: store.today, preferences: store.archive.preferences) {
                        Label("\(fact.name) · \(fact.kind.localizedKind)", systemImage: "calendar").font(.footnote).foregroundStyle(.secondary)
                    }
                    Text("只存于本机 · 不需要账号").font(.caption).foregroundStyle(.secondary)
                }.padding(23)
            }.background(Color.surface).foregroundStyle(Color.ink)
                .toolbar(.hidden, for: .navigationBar)
                .sheet(isPresented: $adding) { EventEditor(event: FrameEvent(title: "", date: store.today.text)) }
                .navigationDestination(for: UUID.self) { id in EventDetail(eventID: id) }
                #if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
                .onAppear {
                    guard !captureDidNavigate else { return }
                    captureDidNavigate = true
                    captureDaily = ProcessInfo.processInfo.arguments.contains("-FrameDateDaily")
                }
                #endif
                .onOpenURL { url in
                    guard url.scheme == "framedate", url.host == "event", let id = UUID(uuidString: url.lastPathComponent), store.archive.events.contains(where: { $0.id == id }) else { return }
                    path = [id]
                }
                .alert("日帧", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) { Button("好") { store.message = nil } } message: { Text(store.message ?? "") }
        }
    }
}
struct RaisedButton: ViewModifier {
    func body(content: Content) -> some View { content.background(Color.surface, in: Circle()).shadow(color: .white, radius: 3, x: -2, y: -2).shadow(color: .black.opacity(0.15), radius: 4, x: 2, y: 3) }
}
struct EventRow: View {
    let event: FrameEvent; let today: CivilDay; let privacy: Bool
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: event.category == "工作" ? "briefcase" : event.annual ? "gift" : "heart").foregroundStyle(event.category == "工作" ? .orange : .red).frame(width: 26)
            VStack(alignment: .leading, spacing: 4) {
                Text(privacy ? "私人日子" : event.title).font(.headline)
                Text(event.date + (event.annual ? " · 每年" : "")).font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if event.pinned { Image(systemName: "pin.fill").font(.caption).foregroundStyle(.orange) }
            CountLabel(days: (try? event.describe(today: today).days) ?? 0, large: false)
            Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
        }.modifier(Raised())
    }
}
struct CountLabel: View {
    let days: Int; var large = true
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(days == 0 ? "就是" : days < 0 ? "已过" : "还有").font(.caption).foregroundStyle(.secondary)
            Text(days == 0 ? "今天" : "\(abs(days))").font(.system(size: large ? 34 : 23, weight: .regular, design: .monospaced)).minimumScaleFactor(0.5)
            if days != 0 { Text("天").font(.caption).foregroundStyle(.secondary) }
        }.accessibilityElement(children: .combine)
    }
}
struct EventHero: View {
    let event: FrameEvent; let today: CivilDay; let privacy: Bool
    var body: some View {
        VStack(spacing: 14) {
            Group {
                if privacy { RoundedRectangle(cornerRadius: 15).fill(.gray.opacity(0.12)).overlay(Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(.secondary)) }
                else if let data = event.photo, let image = UIImage(data: data) { Image(uiImage: image).resizable().scaledToFill() }
                else if let path = Bundle.main.path(forResource: "sunrise", ofType: "jpg"), let image = UIImage(contentsOfFile: path) { Image(uiImage: image).resizable().scaledToFill() }
                else { Rectangle().fill(.orange.opacity(0.1)) }
            }.frame(height: 170).clipped().clipShape(RoundedRectangle(cornerRadius: 15))
            // The image stays sharp; only the frame has a soft highlight.
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(.white.opacity(0.5), lineWidth: 2))
            HStack(spacing: 2) { ForEach(0..<61) { i in Rectangle().fill(i == 30 ? Color.orange : Color.gray.opacity(0.45)).frame(width: 1, height: i % 5 == 0 ? 13 : 6) } }.frame(height: 13)
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(privacy ? "私人日子" : event.title).font(.headline)
                    Text(event.date).font(.caption.monospaced()).foregroundStyle(.secondary)
                }; Spacer(); CountLabel(days: (try? event.describe(today: today).days) ?? 0)
            }
        }.modifier(Raised())
    }
}

struct EventDetail: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.dismiss) private var dismiss
    let eventID: UUID
    @State private var editing = false
    @State private var deleting = false
    private var event: FrameEvent? { store.archive.events.first { $0.id == eventID } }
    var body: some View {
        ScrollView {
            if let event {
                VStack(spacing: 25) {
                    EventHero(event: event, today: store.today, privacy: store.archive.preferences.privacy)
                    VStack(spacing: 18) {
                        LabeledContent("分类", value: event.category); Divider()
                        LabeledContent("目标日", value: event.date); Divider()
                        LabeledContent("重复", value: event.annual ? "每年" : "不重复"); Divider()
                        LabeledContent("提醒", value: event.reminder ? "当天 09:00" : "关闭")
                    }.modifier(Raised())
                    Toggle("设为封面", isOn: Binding(get: { event.pinned }, set: { value in var e = event; e.pinned = value; store.save(e) })).modifier(Raised())
                    Button("删除这个日子", role: .destructive) { deleting = true }.padding()
                }.padding(23)
            }
        }.background(Color.surface).navigationTitle("日子详情").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("编辑", systemImage: "pencil") { editing = true } }
            .sheet(isPresented: $editing) { if let event { EventEditor(event: event) } }
            .confirmationDialog("删除后可通过此前导出的备份恢复", isPresented: $deleting) { Button("删除", role: .destructive) { store.remove(eventID); dismiss() } }
    }
}

struct EventEditor: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.dismiss) private var dismiss
    @State var event: FrameEvent
    @State private var photoItem: PhotosPickerItem?
    @State private var photoError: String?
    var body: some View {
        NavigationStack {
            Form {
                Section("值得记住的日子") {
                    TextField("标题", text: $event.title)
                    DatePicker("日期", selection: Binding(get: { (try? CivilDay(event.date).date(in: store.archive.preferences.zone)) ?? Date() }, set: { event.date = CivilDay(date: $0, zone: store.archive.preferences.zone).text }), displayedComponents: .date)
                        .environment(\.calendar, store.archive.preferences.calendar)
                        .environment(\.timeZone, store.archive.preferences.zone)
                    Picker("分类", selection: $event.category) { ForEach(["工作", "纪念日", "倒计时"], id: \.self) { Text($0) } }
                    Toggle("每年重复", isOn: $event.annual)
                    if event.annual { Picker("闰日遇到平年", selection: $event.leap) { Text("2 月 28 日").tag("feb28"); Text("3 月 1 日").tag("mar1"); Text("只在闰年").tag("skip") } }
                    Toggle("设为封面", isOn: $event.pinned)
                }
                Section {
                    Toggle("当天 09:00 提醒", isOn: $event.reminder)
                    Text("首次启用时请求系统许可。未来提醒按日期排程，最多 60 条；打开应用续排。系统专注模式可能影响投递。").font(.caption).foregroundStyle(.secondary)
                }
                Section("照片") {
                    PhotosPicker(selection: $photoItem, matching: .images) { Label(event.photo == nil ? "选择本机照片" : "更换照片", systemImage: "photo") }
                    if event.photo != nil { Button("移除照片", role: .destructive) { event.photo = nil } }
                    if let photoError { Text(photoError).foregroundStyle(.red) }
                    Text("照片仅存本机共享容器，隐私模式会完全隐藏照片和标题。").font(.caption)
                }
            }.navigationTitle("编辑日子").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("保存") {
                        event.title = event.title.trimmingCharacters(in: .whitespacesAndNewlines)
                        store.save(event)
                        if event.reminder { Task { await store.synchronizeReminders(request: true) } }
                        dismiss()
                    }.disabled(event.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.blocked) }
                }
                .onChange(of: photoItem) { _, item in Task {
                    do {
                        guard let data = try await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return }
                        let scale = min(1, 1400 / max(image.size.width, image.size.height))
                        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                        let reduced = UIGraphicsImageRenderer(size: size).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
                        event.photo = reduced.jpegData(compressionQuality: 0.88)
                    } catch { photoError = "无法读取这张照片，请重试。" }
                } }
        }
    }
}

extension String {
    var localizedKind: String { ["holiday": "法定节假日", "workday": "调休工作日", "festival": "节日", "exam": "考试", "term": "节气"][self] ?? self }
}
