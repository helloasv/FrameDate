# 日帧 iOS 原生应用

SwiftUI，iOS 17+。使用 Xcode 26+、iOS 26 SDK 和 XcodeGen。当前 iOS 源码版本为 **1.0.0 (2)**（`526dfbf`）。Android 仍为 0.1.0 (1)。[本次 Xcode 26.6 检查](https://github.com/helloasv/FrameDate/actions/runs/52492779185/job/162394944616) 已通过模拟器 XCTest 和主应用、组件的未签名设备版 Release 编译。当前未开通 Apple Developer Program，未核实 Team、证书与描述文件；没有有效签名 IPA、真机安装、TestFlight 或商店发行。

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

### 1.0.0 (2) 候选变化与交付边界

[PhotoReveal.swift](Shared/PhotoReveal.swift) 始终以清晰原图垫底，上面叠加固定柔焦、饱和度与对比度的全图层和额外边缘柔焦层。按剩余 365 天到 0 天的连续进度淡出覆盖层，逐渐显出原图；不随日期重算模糊半径。D0 与过去日期直接显示原图。应用进入和日期变化时有轻过渡，详情可主动预览 D365→D0：起点停留 0.65 秒，7 秒渐进，当天停留 1.4 秒后回到真实日期。遵守减少动态效果，WidgetKit 为当前日期的静态呈现。首页、详情与日签排版已调整，小组件移除纸面背景并复用共享水彩裁切；隐私和工作事件规则保留。上述为源码行为，实际效果仍需相应构建与设备验收。

设置新增中英文隐私、支持、许可来源与离线字体声明，版本从 Info.plist 读取；天气每次请求前确认 IP 与城市坐标用途。应用和扩展均随包包含 `PrivacyInfo.xcprivacy`，不表示已完成商店隐私审核。CI 新增版本、隐私清单与正常设备 Release 检查，签名归档工具只做本机导出，见[签名归档手册](../docs/ios-archive.md)。这些源码与测试入口不能代替新版本的实际构建证据。

[日帧官网](https://date.thelinkfx.com/)、[隐私](https://date.thelinkfx.com/privacy/)和[支持](https://date.thelinkfx.com/support/)已通过 HTTPS 公开，移动宽度浏览器检查通过，真机访问仍需复测。隐私页为开发预览，正式运营主体和生效日期待确定。v1 无账号、登录或同步后端；未来边界见[可选账号与同步预留](../docs/account-sync.md)。

### 开发者配置

用 Xcode 正常打开生成的 `FrameDate.xcodeproj`，选择 FrameDate scheme。设备验证需为应用与 Widget 扩展选择同一 Team、注册以下标识，并在两个 Target 启用 App Groups：

- 应用 `io.github.helloasv.FrameDate`
- 扩展 `io.github.helloasv.FrameDate.Widget`
- 共享容器 `group.io.github.helloasv.FrameDate`

项目配置从 `project.yml` 生成，签名信息不写入源码。AppIcon 位于 `App/Assets.xcassets/AppIcon.appiconset`。资源直接引用仓库的 `prototype/media/sunrise.jpg`、`poetry.webp`、`shared/season.webp` 与 `shared/catalog.json`，不要复制私人照片到资源目录。图片通过 ImageIO 按四宫格裁切，索引 0–3 对应 poetry，4–7 对应 season。

应用与组件同时打包并通过 `UIAppFonts` 注册 `shared/fonts/DayInk.ttf`、`DayNote.ttf`、`DayLatin.ttf`，随包保留 `Notices.txt`。中文正文与详情旁白使用 DayNote，即霞鹜文楷 Regular v1.530 的重命名子集；DayInk 保留兼容旧资料，英文仍用 DayLatin。原文栏按语种使用系统字形。不旋转正文或朱印。日期、署名和紧凑组件保留系统字体。资源测试入口检查字体文件与 PostScript 注册名。日签按纸面等比缩放；辅助大字号会改用支持 Dynamic Type 的连续正文，需真机验收。

数据为 schemaVersion 1 本地 JSON，序列化在主 actor，验证后原子写入共享容器；更新保留 `.backup`。重复 ID、损坏数据与未来版本会阻止自动写入，导出可取回原始文件。显式导入会保存带唯一后缀的导入前备份再替换。未实现旧 schema 迁移；未知 schema 一律拒绝。导出包含照片，需用户自行保管。系统备份与换机恢复尚待设备验收。

「删除全部日子」同时清理应用容器中已知的自动备份和导入前备份，保留偏好、心情、明日心愿、天气缓存与公共日签资料；用户自行导出的文件与系统备份由用户管理。

公历日期持久化为 YYYY-MM-DD，按设备或指定时区计算今天。计数用 civil day 差，不除以 86400。年度重复包含当天、不会早于原始日期；闰日支持 2/28、3/1 和仅闰年。Tests 读取仓库相同的 25 组 date-cases.json，另测时区、存储校验与日签优先级。

地区默认 `auto`：先查资料中的可选 `zones` IANA→国家代码映射；只有「跟随设备」才允许回退到设备 Locale 地区。指定未知时区不会套用中国假日；`none` 完全关闭地区日历。地区菜单列出当前资料所有国家，GB 范围明确为英格兰与威尔士。旧记录中明确选择的 CN/US/GB 不被重置。导入允许 auto/none 和大写两字母地区代码。日期选择器与月份标题都使用所选时区和公历。前台每 30 秒检查日期、时区与地区变化，并响应系统显著时间/时区通知，不重建编辑草稿。

中文日签在右上放日期，正文从左到右、从上到下平齐排写，同卡保持同字号；全句或分句随画面留白安排，长句可用三行，避让日期与主要动作，朱印随留白单独落款。文字按原句朗读，引用附一行署名。点正文或右上角信息按钮，可查看中英文、不同的原语言文本、来源链接、旁白与地区日历信息。阿拉伯语、波斯语、希伯来语等原文从右向左排列。`lang`、`aside`、`source` 和目录的 `sources` 均可缺省，旧目录继续可读。中号小组件可在设置中主动切换为事件照片，始终遵守隐私隐藏与工作事件纯文字规则。原文排版、所有地区覆盖和跨时区刷新仍需 Mac/真机视觉验收。

小号与中号 WidgetKit 只读共享数据，预排未来八个本地午夜。应用修改后调用 reloadAllTimelines，实际更新时间仍由系统决定。点击组件打开对应事件。隐私模式同时隐藏标题与照片。数字固定在左侧；D-1 / D0 右侧固定事件，工作事件用文字，其他日期默认展示插画和两行题句，完整文字见应用内日签。当前没有可选自动翻面动画，不能承诺定点刷新。

提醒为用户开启后请求权限，当日 09:00 的非重复系统日历通知，最多近期 60 条，显示排程数量与最晚日期。每次打开或修改后续排；年度事件不会无限自动续排。09:00 已过的当天不补发。长期不打开、权限撤销、跨时区、系统限制与真机投递需要验收。

日签选择顺序：当天地区标记、个人当天事件、次日考试、手选心情、天气、日期指定、everyday；同类按自 1970-01-01 的公历天数 floorMod。目录保留 vertical、bottom、sky 三个兼容版式标识，当前中文使用逐字坐标按自然横排读序呈现，标识不代表强制竖排。2026.12.29.5 仍有 144 条记录、8 幅插画和 730 个排期；本次未新增图片或生图任务，未来月度插画需人工创作审核，现有自动流程仅整理文字、日历候选。手动在线更新只请求公开 catalog JSON，限制 1 MB、验证后缓存；不会上传日期/照片，断网保留最近有效内容。天气支持手动选择，另有用户点击的北京/上海/伦敦/纽约 Open-Meteo 今明预报，仅匹配预报日期，手选优先。没有 GPS，远端可见城市坐标与 IP；每次请求先确认，标注 CC BY 4.0；免费 API 限非商业使用，发行前核对授权。

真机验收包括断网首开、照片方向与大图、Dynamic Type/VoiceOver、CRUD 与导入取消/失败、损坏与未来文件保护、系统时区切换、跨午夜、隐私同步、D365/D0/正计时清晰度、小号/中号组件、通知权限与排程、文件满/恢复、release 体积。未执行的项目不能视为通过。
