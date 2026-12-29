# 日帧 iOS 原生应用

SwiftUI，iOS 17+。使用 Xcode 26+、iOS 26 SDK 和 XcodeGen。版本 0.1.0 (1)。[GitHub macOS 构建与测试](https://github.com/helloasv/FrameDate/actions/runs/52456173286/job/162273819212) 已使用 Xcode 26.6 通过模拟器构建和 XCTest。生产签名、真机、TestFlight 和商店发行尚未验证。

在 Mac 安装完整 Xcode 并完成首次启动，安装 XcodeGen（例如 `brew install xcodegen`）。在仓库根目录运行：

```sh
cd ios
xcodegen generate
xcodebuild -project FrameDate.xcodeproj -scheme FrameDate -sdk iphonesimulator -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project FrameDate.xcodeproj -scheme FrameDate -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO test
```

测试设备名以 `xcrun simctl list devices available` 为准。CI 执行同一 `xcodegen generate` / build / test 命令；测试用的启动模拟器必须已安装。不要以无签名模拟器构建代表设备安装或通知/小组件通过。

### 双机截图与设备编译

在 GitHub Actions 的 [Native iPhone screens](../.github/workflows/iphone.yml) 选择 Run workflow。两台独立的临时模拟器优先选择同一系统上的 iPhone 17 和 17 Pro Max，缺少时尝试 16 系列。以两份 `device.txt` 核实型号、系统、提交和 Xcode 版本。截图只保留 7 天，评审前下载并核对 SHA-256。

- `iphone-*-native` 内的 `home.png`、`daily.png` 分别是主界面和日签。`widget-preview.png` 是应用内承载同一 SwiftUI 视图的样式检查，边距、圆角与尺寸为近似值。
- `iphone-*-springboard` 保存主屏截图、XCTest 附件和控件树。检查截图中是否已退出编辑、组件是否显示实际事件、文字或图片有无截断。仅有附件、测试通过或屏幕上出现应用图标都不足以证明组件显示成功。
- 截图工程只在 CI 临时生成。主应用与 Widget 各自加载样例，使用上海时区的 2027 年 2 月 6 日、虚构事件和随包素材。此流程不验证签名设备的 App Group 同步、真实通知或跨日刷新。禁止把截图构建交付给测试用户。
- 正常工程仍由 `project.yml` 生成。[Mobile and catalog](../.github/workflows/mobile.yml) 单独编译通用 iOS 设备的未签名 Release，核对应用和扩展的日签资料和截图代码标识。这个产物无法直接安装或上传。

### 开发者配置

用 Xcode 正常打开生成的 `FrameDate.xcodeproj`，选择 FrameDate scheme。设备验证需为应用与 Widget 扩展选择同一 Team、注册以下标识，并在两个 Target 启用 App Groups：

- 应用 `io.github.helloasv.FrameDate`
- 扩展 `io.github.helloasv.FrameDate.Widget`
- 共享容器 `group.io.github.helloasv.FrameDate`

项目配置从 `project.yml` 生成，签名信息不写入源码。AppIcon 位于 `App/Assets.xcassets/AppIcon.appiconset`。资源直接引用仓库的 `prototype/media/sunrise.jpg`、`poetry.webp`、`shared/season.webp` 与 `shared/catalog.json`，不要复制私人照片到资源目录。图片通过 ImageIO 按四宫格裁切，索引 0–3 对应 poetry，4–7 对应 season。

应用与组件同时打包并通过 `UIAppFonts` 注册 `shared/fonts/DayInk.ttf`、`DayNote.ttf`、`DayLatin.ttf`，随包保留 `Notices.txt`。画内竖排及 0/2 号插画中文使用 DayInk，其他横排中文与旁白使用 DayNote，英文及拉丁字母原文使用 DayLatin；波斯文、日文等原文保持系统字体。不旋转正文或朱印。日期、署名和紧凑组件保留系统字体。资源测试检查字体文件与 PostScript 注册名；Windows 已以字体真实字宽和行高预检 320/393/440 宽的画内文字，SwiftUI 实际渲染和大字模式仍需模拟器/真机验收。

数据为 schemaVersion 1 本地 JSON，序列化在主 actor，验证后原子写入共享容器；更新保留 `.backup`。重复 ID、损坏数据与未来版本会阻止自动写入，导出可取回原始文件。显式导入会保存带唯一后缀的导入前备份再替换。未实现旧 schema 迁移；未知 schema 一律拒绝。导出包含照片，需用户自行保管。系统备份与换机恢复尚待设备验收。

「删除全部日子」同时清理应用容器中已知的自动备份和导入前备份，保留设置与日签资料；用户自行导出的文件与系统备份由用户管理。

公历日期持久化为 YYYY-MM-DD，按设备或指定时区计算今天。计数用 civil day 差，不除以 86400。年度重复包含当天、不会早于原始日期；闰日支持 2/28、3/1 和仅闰年。Tests 读取仓库相同的 25 组 date-cases.json，另测时区、存储校验与日签优先级。

地区默认 `auto`：先查资料中的可选 `zones` IANA→国家代码映射；只有「跟随设备」才允许回退到设备 Locale 地区。指定未知时区不会套用中国假日；`none` 完全关闭地区日历。地区菜单列出当前资料所有国家，GB 范围明确为英格兰与威尔士。旧记录中明确选择的 CN/US/GB 不被重置。导入允许 auto/none 和大写两字母地区代码。日期选择器与月份标题都使用所选时区和公历。前台每 30 秒检查日期、时区与地区变化，并响应系统显著时间/时区通知，不重建编辑草稿。

中文模式默认保留中文诗句在画内；可选 `original` 与中文不同时，画旁增加原语言衬线文字区并支持阿拉伯语、波斯语、希伯来语等从右向左排列。`lang`、`aside`、`source` 均可缺省，旧目录继续可读；署名与旁白保留，英文模式仍可单独选择。中号小组件可在设置中主动切换为事件照片，始终遵守隐私隐藏与工作事件纯文字规则。原文排版、所有地区覆盖和跨时区刷新仍需 Mac/真机视觉验收。

小号与中号 WidgetKit 只读共享数据，预排未来八个本地午夜。应用修改后调用 reloadAllTimelines，实际更新时间仍由系统决定。点击组件打开对应事件。隐私模式同时隐藏标题与照片。数字固定在左侧；D-1 / D0 右侧固定事件，工作事件用文字，其他日期展示完整图文日签。当前没有可选自动翻面动画，不能承诺定点刷新。

提醒为用户开启后请求权限，当日 09:00 的非重复系统日历通知，最多近期 60 条，显示排程数量与最晚日期。每次打开或修改后续排；年度事件不会无限自动续排。09:00 已过的当天不补发。长期不打开、权限撤销、跨时区、系统限制与真机投递需要验收。

日签选择顺序：当天地区标记、个人当天事件、次日考试、手选心情、天气、日期指定、everyday；同类按自 1970-01-01 的公历天数 floorMod。三个注册版式为 vertical（红印与竖题）、bottom（底部题签）、sky（图内天空文字区）。手动在线更新只请求公开 catalog JSON，限制 1 MB、验证后缓存；不会上传日期/照片，断网保留最近有效内容。天气支持手动选择，另有用户点击的北京/上海/伦敦/纽约 Open-Meteo 今明预报，仅匹配预报日期，手选优先。没有 GPS，远端可见城市坐标与 IP；标注 CC BY 4.0、非商业预览，发行前核对服务使用条件。

真机验收包括断网首开、照片方向与大图、Dynamic Type/VoiceOver、CRUD 与导入取消/失败、损坏与未来文件保护、系统时区切换、跨午夜、隐私同步、D365/D0/正计时清晰度、小号/中号组件、通知权限与排程、文件满/恢复、release 体积。未执行的项目不能视为通过。
