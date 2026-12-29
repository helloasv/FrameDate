#if FRAMEDATE_CAPTURE && targetEnvironment(simulator)
import Foundation

/// Bundled, fictional data used only by the dedicated simulator capture build.
enum CaptureFixture {
    static let today = try! CivilDay("2027-02-06")
    static let date = today.date(in: TimeZone(identifier: "Asia/Shanghai")!)
    static let catalog: Catalog = {
        guard let url = Bundle.main.url(forResource: "catalog", withExtension: "json"),
              let bytes = try? Data(contentsOf: url), let value = try? Catalog.validated(bytes) else {
            preconditionFailure("Capture build requires the bundled catalog")
        }
        return value
    }()
    static let archive: Archive = {
        var value = Archive()
        value.preferences.timeZone = "Asia/Shanghai"
        value.preferences.region = "CN"
        value.preferences.language = "zh"
        let photo = Bundle.main.url(forResource: "sunrise", withExtension: "jpg").flatMap { try? Data(contentsOf: $0) }
        precondition(photo != nil, "Capture build requires the bundled sunrise photo")
        value.events = [
            FrameEvent(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, title: "去海边看日出", date: "2027-02-18", category: "倒计时", pinned: true, photo: photo),
            FrameEvent(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!, title: "设计交稿", date: "2027-02-09", category: "工作"),
            FrameEvent(id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!, title: "小满的生日", date: "2000-03-03", category: "纪念日", annual: true),
            FrameEvent(id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!, title: "我们在一起", date: try! today.adding(-500).text, category: "纪念日")
        ]
        return value
    }()
}
#endif
