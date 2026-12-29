# 日帧 FrameDate 商店发布手册

源码与官方规则核对日期为 2026-12-29。当前 iOS 源码候选为 **1.0.0 (2)**（`526dfbf`），Android 保持 **0.1.0 (1)**。本文提供执行清单，不表示已经签名、安装、上传或上架。项目入口为 [helloasv/FrameDate](https://github.com/helloasv/FrameDate)。网页原型、原生源码、设备安装、商店发行应分别记录证据。

## 当前放行状态

[日帧官网](https://date.thelinkfx.com/)、[在线显影](https://date.thelinkfx.com/try/)、[隐私说明](https://date.thelinkfx.com/privacy/)和[使用支持](https://date.thelinkfx.com/support/)均已开放 HTTPS 访问。网站已检查 DNS、证书、HTTP 跳转及移动宽度下的浏览器布局。公网预览与商店发布分开记录。

| 先后 | 负责人 | 需要完成的事项 |
| --- | --- | --- |
| 1 | 发行人 | 选个人或组织、首发国家和地区、公开运营者与联系渠道。Apple 个人以本人法定姓名展示销售商。组织预备实体资料、授权、工作邮箱和适用的 D‑U‑N‑S。Apple 会员尚未开通，Google Play 账号类型与验证状态待确认。 |
| 2 | 开发 | iOS 核实 Team、两个 Bundle ID 与共用 App Group，生成签名归档。Android 设置需补齐[应用内隐私政策](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en)和支持入口，说明厂商迁移边界。修复文件选择期间页面重建导致的导出、选图与编辑状态丢失风险，限制大图解码尺寸，再用上传密钥签署 AAB。 |
| 3 | 开发与测试 | 真机走完下方矩阵。特别覆盖 iOS 正式权限下的组件数据共享、通知和显影，Android 旋转、开启“不保留活动”、大图选择与取消导出、压缩后的 release、系统组件。保留缺陷和复测记录。 |
| 4 | 发行人与开发 | 按最终构建核对联网和素材授权，补运营者、生效日期及地区合规材料，实测邮箱，提交商店隐私、内容分级、说明与真实截图。 |
| 5 | 发行人与测试者 | 通过测试渠道收集反馈，满足适用的 Play 生产权限条件后再申请。分别提交审核，通过后按选择的地区发布并验证下载链接。 |

尚无签名发行包、TestFlight 或商店版本。v1 免登录，未来可选同步见[架构预留](account-sync.md)。

本版变化包含无纸面背景小组件、共享水彩裁切、照片柔焦显影与主动预览、首页和详情细化、小毛日签随画题字、应用内隐私支持和天气逐次确认、随包隐私清单及离线归档校验工具。[Xcode 26.6 构建记录](https://github.com/helloasv/FrameDate/actions/runs/52492779185)已通过模拟器测试及主应用、组件的未签名设备版编译与隐私清单格式检查。[归档脚本测试](https://github.com/helloasv/FrameDate/actions/runs/52477757512)独立验证隔离目录包含工程需要的日期样例。按[iOS 说明](../ios/README.md)重跑原生验证，再按[本机签名归档手册](ios-archive.md)执行；无会员或签名材料即停在签名前，不上传。

## 固定身份与构建

| 项目 | 当前源码配置 |
| --- | --- |
| 产品 | 日帧 · FrameDate |
| iOS | SwiftUI，最低 iOS 17，支持 iPhone 与 iPad |
| 主应用 Bundle ID | `io.github.helloasv.FrameDate` |
| Widget Bundle ID | `io.github.helloasv.FrameDate.Widget` |
| App Group | `group.io.github.helloasv.FrameDate` |
| Android | Java 与 Views，最低 API 26，compileSdk 与 targetSdk 均为 36 |
| Android applicationId | `io.github.helloasv.framedate` |
| Android 工具链 | JDK 17，Gradle 8.11.1，AGP 8.9.2 |
| 版本 | iOS 1.0.0 (2)，Android versionName 0.1.0 与 versionCode 1 |

先在开发者后台核实这些标识可用且属于正确主体。iOS 主应用与扩展使用同一 Team 并开通同一 App Group。Android 发布配置尚未包含私钥。保管上传密钥与恢复资料，区分上传签名和 Play App Signing 的应用签名，禁止提交私钥、密码或个人账号资料。[Android 签名说明](https://developer.android.com/studio/publish/app-signing)

按 [iOS 构建说明](../ios/README.md) 通过 XcodeGen 生成工程，在 Mac 上执行 Swift 测试、模拟器构建和设备 release 验收。按 [Android 构建说明](../android/README.md) 配置 SDK 36 并构建 APK 与 AAB。源码参考编译和共享日期测试不能替代实际资源打包、扩展签名或设备安装。工具链升级后重新构建并记录实际版本，不以文档中的版本代替命令结果。

## 账号与提交规则

- Apple Developer Program 需合格个人或组织主体，个人身份与双重认证、组织授权和通常所需的 D-U-N-S 应在注册前准备。会员标价每年 99 美元，地区价格以注册页为准。[Apple 注册](https://developer.apple.com/programs/enroll/)
- Google Play Console 注册者须年满 18 岁，标价一次 25 美元，完成适用的身份、组织及设备验证。先决定公开开发者名称、联系信息、定价和销售地区。[Google 注册](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en) · [个人和组织所需资料](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en)
- 最低运行系统与上传 SDK 分开管理。Apple 自 2026-04-28 起要求 Xcode 26 与 iOS 26 SDK 或更新版本，并已预告 2027 年 4 月起使用 iOS 27 SDK 或更新版本。送审当天再次核查，iOS 17 最低运行目标不因此自动改变。[现行门槛](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/) 与 [后续门槛](https://developer.apple.com/app-store/submitting/)
- Google Play 当前手机新应用和更新要求 target API 36 或更高，当前配置为 36。后续 API 门槛按实际送审日期复核。[目标 API 要求](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
- 2023-11-13 后创建的 Google 个人开发者账号，至少需要 12 名测试者连续加入封闭测试 14 天，再申请生产权限。达到天数不等于生产权限自动批准。[封测规则](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)

## 候选构建与设备矩阵

先运行 `npm ci` 与 `npm test`，再运行 `node tools/catalog.cjs --check`。维护者的 `npm run sync` 只生成上游候选文件，须人工核查官方节假日、出处、译作与插画许可后再合入，不能把抓取成功当作内容审核。冻结提交、catalog edition 和构建号，生成 SHA-256 清单。两端 JSON 结构与照片导出不同，不能宣称备份可跨平台通用。

| 验收范围 | 必备场景与证据 |
| --- | --- |
| iOS | iOS 17 与当前系统真机，iPhone 与 iPad，Swift 测试、release 安装、App Group 读写和小号中号 WidgetKit |
| Android | API 26 与 API 36，模拟器及至少一部真机，签名 release 安装、AAB 资源打包、不同桌面宿主的小号中号组件 |
| 日期 | 共享 25 组样例、当天计数、闰日三规则、周年、过去日期、午夜、夏令时、设备与指定时区切换 |
| 数据 | CRUD、置顶排序、导入取消与替换、损坏与未来 schema、重复 ID、磁盘满、进程中断、升级与恢复，失败后原文件仍可取回 |
| 照片与隐私 | 大图方向、纯色背景的居中主体在 D365 可辨表情、D180 细节增多、D0 与正计时无滤镜、隐私同时隐藏标题和照片，通知与两个组件面同步 |
| 系统 | 通知拒绝与撤销、09 时前后、长期不打开、重启、Doze、省电、强制停止后重开、跨日组件延迟与打开应用校正 |
| 联网 | 断网首开、手动 GitHub 更新的成功/超限/损坏/失败、天气选择、逐次确认与取消不请求、无后台自动请求、不上传事件照片心情 |
| 可访问性 | 中英文、字体放大、VoiceOver/TalkBack、对比度与减少动态效果，主要流程无截断 |

iOS 当前提醒只排最近 60 条未来 09 时事件，打开应用后续排。Android 使用每日非精确闹钟，不申请精确闹钟权限。小组件刷新由系统调度。iOS 当前无自动翻面动画，Android 中号由用户切换，D-1 与 D0 固定事件面。商店文案不得承诺秒级必达、自动翻面或全年 365 张独立插画。

截图必须来自待提交原生构建，使用虚构日期、标题与获授权图片。分别准备首页、事件详情、完整图文日签、设置与小号中号组件，覆盖中文和英文及所支持的手机和平板。网页模拟图不能充当原生截图。记录设备、系统、语言、构建号和拍摄日期，再按后台当时要求导出尺寸。下载压缩量、安装占用、AAB、archive 分开测量，1–2 MB 只是未验收目标，不能写成商店承诺。

## 隐私、网页与地区门槛

以 [隐私与支持草稿](privacy.md) 为数据流底稿，检查最终二进制、权限、依赖和所有网络请求后再填写 Apple App Privacy 与 Google Data safety。无账号和无分析 SDK 不等于没有网络数据处理。可选天气发送用户所选城市的固定坐标，GitHub 内容下载及天气请求均暴露 IP。Open-Meteo 可能保留含 IP 与坐标的服务日志，不能把所有请求认定为仅瞬时处理。[Apple 隐私申报](https://developer.apple.com/app-store/app-privacy-details/)、[Google 数据安全](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) 与 [Open-Meteo 条款和隐私](https://open-meteo.com/en/terms)

逐项审核城市坐标是否属于所选位置类型、IP 的用途与保留、收集和共享分类、可选性、第三方角色及例外条件。将结论和依据留在发布记录中，不能预先统一勾选“不收集”。审核 Apple 隐私清单与 required reason API，iOS 候选已加入应用与扩展的 PrivacyInfo.xcprivacy，须核对最终包、声明和实际 API；存在清单不代表已完成隐私审核。[Apple 隐私清单](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files)

天气数据署名为 Open-Meteo.com，采用 CC BY 4.0。当前免费端点限非商业用途。收费、广告、商业主体用途或调用量变化前核查授权与方案，不因应用免费就推定合规。不擅自购买服务或把服务密钥嵌入客户端。[Open-Meteo 使用条件](https://open-meteo.com/en/terms)

发布前由所有者确定运营主体、隐私联系人和有效日期，在现有地址发布正式版政策，并用真机 Safari 和 Chrome 复核两页无需登录即可访问，再将真实 URL 写入后台。支持邮箱 [chizongwang@gmail.com](mailto:chizongwang@gmail.com) 需实测收发。补全分级、出口合规、内容授权、商店联系信息与审核说明。审核说明描述离线使用、照片选择、可选联网、备份差异、提醒和组件限制，无登录就不要编造演示账号。

中国大陆分发单独放行。由主体向平台及主管部门核实适用的 APP/ICP 备案、主体一致性、图文内容出版资质和其他分类要求，保留答复及材料。内置诗文、插画及其制作方式应如实说明，必要时核查合成内容标识和安全评估材料。项目使用预制生成插画，需按实际分发方式核实申报范围并保留判断依据。Android 国内渠道另按各店现行要求核查，不以 Play 通过替代。材料未核定前不选择中国大陆地区。[App 信息与 ICP](https://developer.apple.com/cn/help/app-store-connect/reference/app-information/app-information/) · [Apple 中国大陆合规说明](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/)

## 按顺序放行

1. 完成本地测试与两端原生 release 构建，再做真机安装、数据恢复和上述矩阵。未执行项保持待验收。
2. 固定源码提交、内容版本、签名身份、构建号、设备记录、已知限制和附件校验值。清理秘密、私人照片和私人日期，核对代码及美术内容各自许可。
3. 确认公开仓库和支持隐私网页可达，审核全部商店字段。网站、仓库公开和商店上传分别取得对应发布授权。
4. 获授权后走 TestFlight 内测及适用外测审核，Google 内测与适用封测，记录真实安装与反馈修复。TestFlight 构建可测试 90 天，不代表永久下载渠道。[TestFlight 说明](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/)
5. 所有门槛通过后由所有者批准提审。分别记录已上传、审核中、获批和已上线，真实商店链接出现后再更新下载入口。AAB 是上传物，普通 IPA 不是所有设备都能安装的公开下载。
6. GitHub release 说明列真实变化、升级备份规则、已知限制、验证范围与实际附件。更新可用时采用平台分阶段放量。日期错误、数据丢失和严重提醒失败应暂停扩散并用更高构建号修复，暂停不会自动回退已安装数据。

当前签名、双端商店构建、真机矩阵、运营主体、正式隐私政策、测试邀请、地区资格和商店链接均需发布者提供可核验记录。本手册不执行推送、网站部署、付费服务开通或商店提交。
