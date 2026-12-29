import SwiftUI

enum AppVersion {
    static var display: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "—"
        let build = info["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }
}

struct PrivacyView: View {
    @EnvironmentObject private var store: EventStore
    private var english: Bool { store.archive.preferences.language == "en" }
    private func copy(_ zh: String, _ en: String) -> String { english ? en : zh }

    var body: some View {
        Form {
            Section(copy("保存在设备上", "On your device")) {
                Text(copy("无需账号。应用没有广告、分析 SDK 或开发者云同步。事件、照片副本、偏好、心情、明日心愿与天气缓存保存在本机应用和 WidgetKit 共用的 App Group 文件。不开启可选联网也能使用内置内容。", "No account is required. The app has no advertising, analytics SDK or developer cloud sync. Events, photo copies, preferences, moods, tomorrow's intention and cached weather are stored locally in App Group files shared with WidgetKit. Bundled content works offline."))
                Text(copy("照片由系统选择器逐张授权，不扫描整个相册，不使用 GPS。移除应用内照片不会删除原始照片。系统照片或文件服务可能自行下载云端内容。", "Photos are selected through the system picker; the app does not scan your library or use GPS. Removing an app photo does not delete its original. System photo or file services may download cloud content."))
            }
            Section(copy("由你发起的联网", "Networking you choose")) {
                Text(copy("手动更新从 raw.githubusercontent.com/helloasv/FrameDate/main/shared/catalog.json 下载公开日历与日签 JSON（最多 1 MB）。GitHub/CDN 可见 IP、请求路径及网络元数据。不会发送事件、照片、心情或个人日期；失败保留原缓存。", "Manual updates download public calendar and daily-card JSON (up to 1 MB) from raw.githubusercontent.com/helloasv/FrameDate/main/shared/catalog.json. GitHub/CDN can see your IP address, request path and network metadata. Events, photos, moods and personal dates are not sent. Failed updates retain the valid cache."))
                Text(copy("天气在每次确认后向 api.open-meteo.com 发送菜单中城市的固定经纬度，获取今明天气。Open-Meteo 可见 IP、坐标与请求元数据，并可能保留服务日志；这不是 GPS 或你的精确位置。服务可能在境外处理请求。可随时改用手动天气。", "After confirmation for each request, weather sends the menu city's fixed latitude and longitude to api.open-meteo.com for today's and tomorrow's forecast. Open-Meteo sees your IP address, coordinates and request metadata and may retain service logs. This is not GPS or your precise location. Requests may be processed abroad. Manual weather remains available."))
                Text(copy("没有定时后台联网。停止请求不清除已缓存内容。打开下方外部链接时，相应网站可见网络请求与 IP，并适用其政策。", "There is no scheduled background networking. Stopping requests does not erase cached content. Opening external links below sends network requests and exposes your IP address to those sites under their policies."))
                external(copy("GitHub 隐私声明", "GitHub privacy statement"), "https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement")
                external(copy("Open-Meteo 条款与隐私", "Open-Meteo terms & privacy"), "https://open-meteo.com/en/terms")
            }
            Section(copy("组件、提醒与隐私模式", "Widgets, reminders & privacy mode")) {
                Text(copy("小组件从本机读取资料，系统决定刷新时机。隐私模式隐藏具体标题与照片，并为之后排程的提醒使用通用标题。已经投递的通知、旧组件快照、系统截图与共享屏幕可能仍有旧内容，请自行清理并核对刷新。隐私模式不加密文件或导出备份。", "Widgets read local data; the system controls refresh timing. Privacy mode hides specific titles and photos and uses generic titles when reminders are rescheduled. Delivered notifications, older widget snapshots, screenshots and shared screens may retain earlier content; clear them and check refreshes yourself. Privacy mode does not encrypt files or exported backups."))
                Text(copy("提醒由系统本地通知投递，需通知许可。只排最近 60 条未来 09:00 的已开启提醒事件，打开应用后续排。专注模式、省电、权限及长期未打开应用都可能影响投递。可在系统设置撤销许可；请勿把提醒作为关键事务保证。", "Reminders are local system notifications requiring permission. The app schedules the next 60 enabled future reminders for 09:00 and replenishes them when opened. Focus, low power, permissions and long periods without opening the app can affect delivery. Permission can be revoked in system settings; reminders are not a guarantee for critical tasks."))
            }
            Section(copy("备份与删除边界", "Backup & deletion")) {
                Text(copy("JSON 导出包含事件、照片与偏好，没有额外密码加密。请妥善保管；导出到云盘或分享由你选择的服务处理。导入会替换现有资料，并另存导入前文件；正常保存也保留上一份有效文件。逐条删除后，旧备份仍可能保留该记录。", "JSON exports contain events, photos and preferences without additional password encryption. Keep them private; cloud export or sharing is handled by services you choose. Import replaces current data and retains a pre-import file; normal saves also retain the previous valid file. Deleting one event may leave it in older backups."))
                Text(copy("“删除全部日子”清除事件、应用内照片及已知历史备份，保留偏好、心情、明日心愿、天气缓存和公共日签资料。若提示删除失败，部分副本可能仍保留。Apple 系统备份、自行导出的文件、云盘、原始照片、已分享文件及已投递通知须另外清理。应用无法替你删除这些外部副本。", "Delete all events clears events, app photo copies and known historical backups. Preferences, moods, tomorrow's intention, cached weather and public daily-card data remain. A deletion error may leave some copies. Apple system backups, exported files, cloud drives, original photos, shared files and delivered notifications require separate removal. The app cannot delete those external copies for you."))
                Text(copy("本机文件可能进入 Apple 系统备份。系统中的“卸载 App”可能保留数据，与“删除 App”不同。请在系统储存与备份设置核对。维护者无法远程读取、找回或删除你的本地记录。", "Local files may be included in Apple system backups. Offload App can retain data and differs from Delete App. Check system storage and backup settings. Maintainers cannot remotely read, recover or delete your local records."))
            }
            Section(copy("支持与反馈", "Support & feedback")) {
                external(copy("日帧隐私网页", "FrameDate privacy website"), "https://date.thelinkfx.com/privacy/")
                external(copy("日帧支持网页", "FrameDate support website"), "https://date.thelinkfx.com/support/")
                Text(copy("GitHub Issues 是公开渠道。请只提交应用版本、系统、时区与虚构数据的复现步骤，不上传私人备份、人脸、账号或真实纪念日。应用不会自动发送诊断。主动提交的内容由 GitHub 保存并可能公开；请通过该平台管理或删除。", "GitHub Issues is public. Share the app version, OS, time zone and reproduction steps with fictional data; do not upload private backups, faces, accounts or real personal dates. The app sends no automatic diagnostics. GitHub stores your submitted feedback and may make it public; manage or delete it through that platform."))
                external(copy("打开项目支持 Issues", "Open project support Issues"), "https://github.com/helloasv/FrameDate/issues")
                Text("FrameDate \(AppVersion.display)").font(.caption).foregroundStyle(.secondary)
            }
            Section(copy("许可与来源", "Licenses & sources")) {
                NavigationLink(copy("浏览素材、字体与数据声明", "Browse art, font & data credits")) { CreditsView(english: english) }
            }
        }
        .navigationTitle(copy("隐私与支持", "Privacy & support"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func external(_ title: String, _ address: String) -> some View {
        Link(title, destination: URL(string: address)!)
    }
}

private struct CreditsView: View {
    let english: Bool
    private func copy(_ zh: String, _ en: String) -> String { english ? en : zh }
    var body: some View {
        Form {
            Section(copy("小毛水彩与文字", "Xiaomao watercolors & text")) {
                Text(copy("两组水彩与图标由项目使用 OpenAI 图像生成工具创作。项目贡献的原画、编辑文字与译文可在本项目及其分支中使用、改编和再分发，须署名 FrameDate；不授予名称或角色的专有权。文学原文与日帧译文分别署名，画面为意象搭配。", "The two watercolor sets and icon were created for this project with OpenAI image generation. Project-contributed original art, editorial copy and translations may be included, adapted and redistributed in this project and its forks with credit to FrameDate; no exclusive rights in the name or mascot are granted. Literary originals and FrameDate translations are credited separately; illustrations are thematic pairings."))
                external(copy("创作规范与母版来源", "Art guide & master source"), "https://github.com/helloasv/FrameDate/blob/main/docs/xiaomao.md")
                external(copy("创作提示词记录", "Art prompt records"), "https://github.com/helloasv/FrameDate/blob/main/docs/art-prompts.md")
                external(copy("文学底本与逐条出处", "Literary editions & individual sources"), "https://github.com/helloasv/FrameDate/blob/main/docs/world-sources.md")
            }
            Section(copy("莫奈 · 印象，日出", "Monet · Impression, Sunrise")) {
                Text(copy("Claude Monet，1872，藏于 Musée Marmottan Monet。随附 sunrise.jpg 来自 Wikimedia Commons 的 960 px 复制图；来源将画作及忠实复制图标注为公有领域。保留原作者和馆藏，不主张新的版权。", "Claude Monet, 1872, Musée Marmottan Monet. Bundled sunrise.jpg is the 960 px reproduction from Wikimedia Commons, which identifies the work and faithful reproduction as public domain. Original artist and collection are credited; no new copyright is claimed."))
                external(copy("原始图像与许可说明", "Original image & rights statement"), "https://commons.wikimedia.org/wiki/File:Monet_-_Impression,_Sunrise.jpg")
                external(copy("项目素材记录", "Project media records"), "https://github.com/helloasv/FrameDate/blob/main/prototype/media/NOTICE.md")
            }
            Section(copy("手写字体", "Handwritten fonts")) {
                Text("DayInk ← Zhi Mang Xing · © 2018 The Zhi Mang Xing Project Authors\nDayNote ← 霞鹜文楷 / LXGW WenKai Regular v1.530 · © 2021–2026 LXGW; © 2020 The Klee Project Authors\nDayLatin ← Caveat · © 2014 The Caveat Project Authors")
                Text(copy("以上为改名子集，按 SIL Open Font License 1.1 分发。完整声明随应用内置，可离线阅读。", "These are renamed subsets distributed under the SIL Open Font License 1.1. Full notices are bundled and readable offline."))
                NavigationLink(copy("完整字体许可与版权声明", "Full font licenses & copyright notices")) {
                    ScrollView {
                        Text(fontNotices).font(.system(.footnote, design: .monospaced)).textSelection(.enabled).padding()
                    }.navigationTitle(copy("字体许可", "Font licenses"))
                }
                external("Zhi Mang Xing", "https://github.com/googlefonts/zhimangxing")
                external("霞鹜文楷 / LXGW WenKai", "https://github.com/lxgw/LxgwWenKai/tree/v1.530")
                external("Caveat", "https://github.com/googlefonts/caveat")
            }
            Section(copy("公共日历、诗文与天气", "Calendar, literature & weather")) {
                Text(copy("唐诗选句来自 Chinese Poetry；中国大陆排期来自 Holiday CN，节气及传统历法来自 lunar-javascript。其他地区使用 Holidays、IANA/tzdata；英格兰与威尔士资料按 Open Government Licence v3.0，美国联邦日期参照 OPM。临时、地方与预估日期请核对官方公告。", "Tang selections use Chinese Poetry; mainland schedules use Holiday CN, with terms and traditional-calendar calculations from lunar-javascript. Other regions use Holidays and IANA/tzdata; England and Wales data is under Open Government Licence v3.0 and U.S. federal dates follow OPM. Verify provisional, local and changed dates against official announcements."))
                Text("Weather data by Open-Meteo.com · CC BY 4.0")
                Text(copy("预报代码转为日签天气标签。免费 API 限非商业用途，分发及商业使用须遵守其服务条款。", "Forecast codes are converted to daily-card weather tags. The free API is restricted to non-commercial use; distribution and commercial use must follow the service terms."))
                external("Open-Meteo", "https://open-meteo.com/")
                external("CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/")
                external(copy("数据来源与第三方许可证索引", "Data sources & third-party license index"), "https://github.com/helloasv/FrameDate/blob/main/legal/NOTICE.md")
                external("Chinese Poetry", "https://github.com/helloasv/FrameDate/blob/main/legal/chinese-poetry.txt")
                external("Holiday CN", "https://github.com/helloasv/FrameDate/blob/main/legal/holiday-cn.txt")
                external("lunar-javascript", "https://github.com/helloasv/FrameDate/blob/main/legal/lunar-javascript.txt")
                external("Holidays", "https://github.com/helloasv/FrameDate/blob/main/legal/holidays.txt")
                external("tzdata", "https://github.com/helloasv/FrameDate/blob/main/legal/tzdata.txt")
                external("Open Government Licence v3.0", "https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/")
            }
            Section(copy("软件", "Software")) {
                Text("© 2026 FrameDate contributors · MIT License")
                external(copy("完整软件许可证", "Full software license"), "https://github.com/helloasv/FrameDate/blob/main/LICENSE")
                Text(copy("软件许可不替代素材、字体和文学底本各自的权利说明。", "The software license does not replace the separate rights statements for art, fonts and literary source editions."))
            }
        }.navigationTitle(copy("许可与来源", "Licenses & sources"))
    }

    private var fontNotices: String {
        guard let url = Bundle.main.url(forResource: "Notices", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return copy("无法读取随附字体声明。请重新安装完整应用，或查看项目 shared/fonts/Notices.txt。", "Bundled font notices could not be read. Reinstall the complete app or consult shared/fonts/Notices.txt in the project.")
        }
        return text
    }

    private func external(_ title: String, _ address: String) -> some View {
        Link(title, destination: URL(string: address)!)
    }
}
