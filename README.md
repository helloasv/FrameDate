# 日帧 · FrameDate

[![Build](https://github.com/helloasv/FrameDate/actions/workflows/mobile.yml/badge.svg)](https://github.com/helloasv/FrameDate/actions/workflows/mobile.yml)

记录值得等的日子。把照片放上桌面，越临近那天，照片的纹理和色彩越清晰。日历的另一面，是一只系红领巾的小黑猫和今天的一句话。

**iOS 1.0.0 (2) 开发候选 · Android 0.1.0 (1) 源码预览**　支持 iOS 17+ 和 Android 8+。无需注册，尚无商店版本。

新春那页，小毛坐在亮灯的门口。「回家不用带好消息，你回来，就是好消息。」中文题字随画里的留白排布。点开日签详情可以读原文、看译文、查出处。

在 iPhone 上，打开有照片的日子，点「预览一年显影」，从一年前到当天的显影过程用 7 秒播放，首尾各停留片刻。首日就能认出表情，直到当天恢复原图。桌面组件按当天进度显示，水彩纸边会融入底色。

<p><img src="site/assets/home.png" width="30%" alt="iPhone 首页"><img src="site/assets/daily.png" width="30%" alt="春节日签"><img src="site/assets/widget-preview.png" width="30%" alt="组件样式"></p>

上图来自 iPhone 17 模拟器，使用虚构事件。右图为应用内组件样式预览。[官网源码](site/README.md) · [签名归档](docs/ios-archive.md) · [未来可选同步](docs/account-sync.md)

## 在手机上

- 工作、倒数、纪念日、每年重复、闰日选择、本机照片、隐私模式、本地提醒和小中号组件。提醒投递与更新受系统调度。
- 时区决定今天是哪一天，地区决定采用哪份节假日表。可以随设备、指定时区、固定地区或关闭地区节日。美国为联邦日历，英国目前采用英格兰及威尔士日历。各国地方假期与临时调休不保证完整。
- 2026–2027 两年共 730 个基础排期，245 个国家和地区的日历，511 个时区标识。144 条图文搭配 8 幅插画，包含原文与中译、节气、节日、鼓励和日常白话。日签会复用插画和文字。
- 离线即可选签。可以手动更新公开资料或按指定城市取今明天气。事件、照片和心情不发给日签服务。中国大陆高考只收录已核对的 2026 年全国统考日期。

## 本地运行

预览与内容校验使用 Node.js 22 或更新版本。仓库内已有两端运行时使用的 [catalog.json](shared/catalog.json)，构建原生客户端不依赖 Node 或 Python。

```sh
npm ci --ignore-scripts
npm test
node tools/catalog.cjs --check
npm run preview
```

直接打开 `output/Daily.html` 试用全球日签，或打开 `FrameDate.html`、`Widgets.html` 和 `Xiaomao.html` 查看早期交互稿、组件与创作单。网页样例和手机资料相互独立。打开 [显影交互页](docs/reveal.html) 可以拖动日期或选择自己的照片，仅在浏览器本地渲染。

- [iOS 构建与测试](ios/README.md) · SwiftUI、WidgetKit、XcodeGen
- [Android 构建与测试](android/README.md) · 原生 Java Views、AppWidget、Gradle
- [资料更新与选签](docs/content.md) · [文学底本](docs/world-sources.md) · [小毛创作规范](docs/xiaomao.md)
- [发布清单](docs/release.md) · [隐私与支持草稿](docs/privacy.md) · [变更记录](CHANGELOG.md)

欢迎通过 [Issues](https://github.com/helloasv/FrameDate/issues) 报告日期、排版和译文问题。请附公开依据、系统版本和时区，避免提交私人照片、真实纪念日或备份文件。

代码按 [MIT](LICENSE) 开源。字体、数据、插画与引文见[授权和来源](legal/NOTICE.md)。
