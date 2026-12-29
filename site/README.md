# 日帧官网

四个静态页面面向 iOS 1.0.0 开发预览，目标站点为 `https://date.thelinkfx.com/`。支持和隐私页固定为 `/support/`、`/privacy/`。站点只提供产品信息和反馈入口，没有用户数据库或登录功能。账号扩展计划见[预留方案](../docs/account-sync.md)。

在仓库根目录运行 `python -m http.server 8080 --bind 127.0.0.1 --directory site`，访问 `http://127.0.0.1:8080/`。分别检查 320、390、768 和桌面宽度，确认图片、目录链接、反馈邮箱与折叠问答均可用。

## 更新

- 将同一次 iPhone 17 模拟器工作流的 `home.png`、`daily.png`、`widget-preview.png` 原图放在 assets 下。仅展示虚构事件和项目授权素材。当前图来自[原生工作流](https://github.com/helloasv/FrameDate/actions/runs/52492779184)。`season.webp` 与 shared 下的副本保持一致。
- 仅部署 index.html、styles.css、assets 中上述四张图片和三个子目录中的 index.html。按文件核对 SHA-256，不发布 README、仓库、备份或部署配置。准备独立站点根目录和主机名，切换前后验证配置、HTTPS、缺失资源返回 404 以及原有站点正常。禁止目录索引和访问日志，错误日志仅限严重级别。页面不需要脚本、外部图片、第三方字体或 Cookie。
- 首发前确认运营者、政策生效日期、适用市场和实际分发包。核对主机日志策略、邮箱收件与支持响应，再从外网复核所有面向用户的地址。没有商店公开链接时不展示下载按钮。
