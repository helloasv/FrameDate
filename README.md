# 日帧 · FrameDate

[**体验照片显影 →**](https://date.thelinkfx.com/try/)　[官网](https://date.thelinkfx.com/)　[翻小毛日签](https://date.thelinkfx.com/#daily)　[四季短片](https://date.thelinkfx.com/assets/xiaomao.mp4)　[使用帮助](https://date.thelinkfx.com/support/)　[隐私说明](https://date.thelinkfx.com/privacy/)

一张照片，越靠近约定的那天，纹理和色彩就越清晰。把倒数放上桌面，抬眼就知道还有多久。再翻到今天的日签，读一段话，看一只系红领巾的小黑猫。

<p align="center">
  <img src="site/assets/home.webp" width="31%" alt="iPhone 17 首页，距离去海边看日出还有 12 天">
  <img src="docs/screens/android-daily.webp" width="30.3%" alt="Android 水彩日签，行到水穷处，坐看云起时">
  <img src="docs/screens/ios-widgetkit.webp" width="31%" alt="iPhone 17 Pro Max 系统桌面，中号日帧组件并排显示倒数与新春日签">
</p>

从左到右依次为 [iPhone 17 首页](site/assets/home.png)、[Android 日签](https://github.com/helloasv/FrameDate/actions/runs/52492779257) 和 [iPhone 17 Pro Max 系统桌面](https://github.com/helloasv/FrameDate/actions/runs/52492779184/attempts/2)。截图来自原生模拟器，使用示例日子。桌面中保留了自动化测试工具的图标。

## 先试试

- **照片显影**　在[网页体验](https://date.thelinkfx.com/try/)拖动日期，或用 7 秒看完一年。可以切换原图，也可以选自己的照片。照片只在当前浏览器里显示，无需登录，不会上传。
- **一幅画，一句话**　[新春日签](site/assets/daily.png)里，小毛坐在亮灯的门口。「回家不用带好消息，你回来，就是好消息。」[网页翻读四季](https://date.thelinkfx.com/#daily)，看灯下的雪、伞边的雨和海面上的光。手机端提供静态日签，可以查看原文、译文和出处。
- **桌面小组件**　[查看四种样式](site/assets/widget-preview.png)。倒数每天变化，隐私模式可隐藏照片与标题。组件按系统调度刷新。

| 版本 | 当前进度 | 运行方式 |
| --- | --- | --- |
| iOS 1.0.0 (2) · iOS 17+ | 模拟器与未签名构建已验证，尚未开放 TestFlight 或 App Store 下载 | [SwiftUI 与 WidgetKit](ios/README.md) |
| Android 0.1.0 (1) · Android 8+ | 已生成调试 APK 与未签名 AAB，尚未在 Google Play 上架 | [Java Views 与 AppWidget](android/README.md) |

[![Build](https://github.com/helloasv/FrameDate/actions/workflows/mobile.yml/badge.svg)](https://github.com/helloasv/FrameDate/actions/workflows/mobile.yml)　[上架准备](docs/release.md) · [官网源码](site/README.md) · [签名归档](docs/ios-archive.md) · [未来可选同步](docs/account-sync.md)

## 在手机上

- 工作、倒数、纪念日、每年重复、闰日选择、本机照片、隐私模式、本地提醒和小中号组件。提醒投递与更新受系统调度。
- 时区决定今天是哪一天，地区决定采用哪份节假日表。可以随设备、指定时区、固定地区或关闭地区节日。美国为联邦日历，英国目前采用英格兰及威尔士日历。各国地方假期与临时调休不保证完整。
- 2026–2027 两年共 730 个基础排期，245 个国家和地区的日历，511 个时区标识。144 条图文搭配 8 幅插画，包含原文与中译、节气、节日、鼓励和日常白话。日签会复用插画和文字。新版中文题字按语意横排两到三行，可在[官网翻页](https://date.thelinkfx.com/#daily)查看。仓库里的原生截图记录了早期布局。
- 离线即可选签。可以手动更新公开资料或按指定城市取今明天气。事件、照片和心情不发给日签服务。中国大陆高考只收录已核对的 2026 年全国统考日期。

## 本地运行

预览与内容校验使用 Node.js 22 或更新版本。仓库内已有两端运行时使用的 [catalog.json](shared/catalog.json)，构建原生客户端不依赖 Node 或 Python。

```sh
npm ci --ignore-scripts
npm test
node tools/catalog.cjs --check
npm run preview
```

直接打开 `output/Daily.html` 试用全球日签，或打开 `FrameDate.html`、`Widgets.html` 和 `Xiaomao.html` 查看早期交互稿、组件与创作单。网页样例和手机资料相互独立。本地也可直接打开 [显影原型文件](docs/reveal.html)。要复现官网体验，请按[运行说明](site/README.md)启动本地静态服务。

- [iOS 构建与测试](ios/README.md) · SwiftUI、WidgetKit、XcodeGen
- [Android 构建与测试](android/README.md) · 原生 Java Views、AppWidget、Gradle
- [资料更新与选签](docs/content.md) · [文学底本](docs/world-sources.md) · [小毛创作规范](docs/xiaomao.md)
- [发布清单](docs/release.md) · [隐私与支持草稿](docs/privacy.md) · [变更记录](CHANGELOG.md)

欢迎通过 [Issues](https://github.com/helloasv/FrameDate/issues) 报告日期、排版和译文问题。请附公开依据、系统版本和时区，避免提交私人照片、真实纪念日或备份文件。

代码按 [MIT](LICENSE) 开源。字体、数据、插画与引文见[授权和来源](legal/NOTICE.md)。
