# 日帧官网

[官网](https://date.thelinkfx.com/) · [照片显影](https://date.thelinkfx.com/try/) · [四季日签](https://date.thelinkfx.com/#daily) · [关于](https://date.thelinkfx.com/about/) · [支持](https://date.thelinkfx.com/support/) · [隐私](https://date.thelinkfx.com/privacy/)

这是 iOS 1.0.0 与 Android 0.1.0 的静态开发预览。交互在浏览器本地完成。站点没有登录、照片上传、用户数据库或同步服务。未来可选同步见[预留方案](../docs/account-sync.md)。

## 在本机查看

在仓库根目录执行 `python -m http.server 8080 --bind 127.0.0.1 --directory site`，打开 [本地首页](http://127.0.0.1:8080/)。仓库已带运行所需资源。

- 用 320、390、768、1360 四种宽度检查五页，核对页头、标签图标、页内链接、邮箱与折叠问答。
- 首页在原生截图的封面位置模拟 7 秒显影：清晰原图垫底，固定柔焦覆盖层按剩余天数连续淡出。拖动滑杆，对照日期、剩余天数和清晰度。验证暂停、重播、离屏停止、减少动态效果和禁用脚本后的静态回退。
- 试着左右滑动、按方向键和连续翻页。日签采用应用的字位、朱印和水彩，中文 DayNote 基于霞鹜文楷 Regular v1.530 子集，DayInk 保留兼容。正文从左到右、从上到下平齐同字号，按句长与留白安排全句或分句，部分三行，避让右上日期，落款随画。网页四页日期是选读样例。雪、雨、波光和落叶由 Canvas 绘制。暂停后画面应静止，离屏不再请求新帧。16 秒[无声短片](assets/xiaomao.mp4)由这四页生成，只有点播放才加载；调整字位后需重新生成，旧短片不能作为新排版的验证证据。
- 在 /try/ 拖到首日和当天，对照原图。试用本机照片，检查无上传、清除后恢复示例、损坏文件有提示。不要在测试资源或提交中放入私人照片、事件或账号信息。

## 更新素材

- 目录 2026.12.29.5 仍为 144 条记录、8 幅插画、730 个排期。本次未新增插画或生图任务。未来月度图片需逐幅创作与人工审核；当前自动流程仅整理文字和日历候选，不自动新增网站插画。
- 修改日签要同步 [shared/catalog.json](../shared/catalog.json) 及[共享字体](../shared/fonts/Notices.txt)。安装 fonttools 4.65.0、brotli 和 FFmpeg 后，运行 `python site/prepare.py`。脚本从应用图标生成多尺寸 favicon、Apple 触屏及清单图标，并从共享目录提取四张日签、手写字体子集、字体许可和示例画作。发布前核对每页字序、图文位置和两字朱印。若更新了四季选读，重新录制短片并核对时长与体积。
- 首页三张 PNG 分别为 home、daily、widget-preview，取自[原生工作流](https://github.com/helloasv/FrameDate/actions/runs/52492779184)的同一台 iPhone 17。只展示示例资料。替换首页时复核 phone.css 的定位。season.webp 与 shared 的水彩一致。
- 每张 PNG 保留原始尺寸，生成同名 WebP。以第一张为例，运行 `ffmpeg -i site/assets/home.png -c:v libwebp -quality 91 -compression_level 6 site/assets/home.webp`。picture 元素为旧浏览器保留 PNG。

## 部署检查

1. 运行 `python site/package_site.py`，只部署生成的 31 文件归档，按清单核对 SHA-256。不要公开开发脚本、仓库、备份或服务器配置。
2. 独立主机名，配置 HTTPS 和 HTTP 跳转。仅首页和 /try/ 可执行本站脚本。首页允许本站字体和视频，/try/ 允许本地 blob 图片。页面禁止外部嵌入、联网脚本请求和表单提交。保留 nosniff 与 no-referrer。关闭目录索引和常规访问日志，错误日志仅限严重级别。
3. 校验配置后切换到已核对的目录，保留上一版以便回退。复测公网资源、视频分段读取、无登录打开、无外部请求、缺失路径 404 以及原有站点正常。
4. 上架前核实运营者、政策生效日期、适用地区、邮件收发和最终二进制数据行为。当前未上架，官网不提供正式安装链接。
