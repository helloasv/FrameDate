# 原型离线素材来源

取得并核验于 2026 年 12 月 29 日。字体与两幅油画均为源站文件直接下载，仅本地重命名，没有重新编码、缩放、裁切或生成。图像使用 Wikimedia 已预缩放的 960 px JPEG，保留画作笔触与细节。

## iA Writer Mono

`ia.woff2` 为 Latin、400、normal 子集，8720 字节，供原型离线字体使用。此子集不提供中文字形，中文需由页面声明的系统字体回退显示。

下载使用指定的 [Fontsource latest URL](https://cdn.jsdelivr.net/fontsource/fonts/ia-writer-mono@latest/latin-400-normal.woff2)，响应文件名解析为 `ia-writer-mono_6.0.0_latin-400-normal.woff2`。另核验 [6.0.0 固定地址](https://cdn.jsdelivr.net/fontsource/fonts/ia-writer-mono@6.0.0/latin-400-normal.woff2)内容哈希相同，文件魔数为 `wOF2`。

SHA-256 为 `4200152a7aa476fde6de6610967af61f7a709ea3739eb26e57857452a4a0d2ca`。

许可证为 SIL Open Font License 1.1。[Fontsource 字体说明](https://fontsource.org/fonts/ia-writer-mono/about)及[6.0.0 包清单](https://cdn.jsdelivr.net/npm/@fontsource/ia-writer-mono@6.0.0/package.json)均标注 OFL-1.1。完整许可证与版权声明原样保存在相邻的 `OFL.txt`，4506 字节，与[6.0.0 许可证原文](https://cdn.jsdelivr.net/npm/@fontsource/ia-writer-mono@6.0.0/LICENSE)逐字相同。

版权人为 Information Architects Inc.，2018，保留字体名称 iA Writer。其所基于的 IBM Plex 版权人为 IBM Corp.，2017，保留字体名称 Plex。字体文件没有改动。随项目分发时保留 `OFL.txt`，字体不归入项目候选 MIT 代码许可。

## 印象・日出

`sunrise.jpg` 为 Claude Monet 的 *Impression, Sunrise*，1872 年，布面油画，藏于 Musée Marmottan Monet。取得自 [Wikimedia Commons 文件页](https://commons.wikimedia.org/wiki/File:Monet_-_Impression,_Sunrise.jpg)列出的 [960 px JPEG](https://thumb.wikimedia.org/wikipedia/commons/thumb/5/59/Monet_-_Impression%2C_Sunrise.jpg/960px-Monet_-_Impression%2C_Sunrise.jpg)。

实际尺寸为 960 × 745，164632 字节。SHA-256 为 `323304a644bdbb5acdde292d8cfb2f87d64725f7ed8503bcd49ffcbc36fd9ed2`。

文件页许可栏标注 public domain，并说明画家于 1926 年去世，该作品满足页面列明的来源国与美国公有领域条件。以页面的作品及复制品说明作为本次采用依据，不将 Wikimedia 网页文字的许可误用于画作。

## 阿让特伊的罂粟花田

`field.jpg` 为 Claude Monet 的 *The Poppy Field near Argenteuil*，1873 年，布面油画，藏于 Musée d’Orsay。图像来源为 Google Arts & Culture，经 [Wikimedia Commons 文件页](https://commons.wikimedia.org/wiki/File:Claude_Monet_-_Poppy_Field_-_Google_Art_Project.jpg)提供，下载其 [960 px JPEG](https://thumb.wikimedia.org/wikipedia/commons/thumb/8/89/Claude_Monet_-_Poppy_Field_-_Google_Art_Project.jpg/960px-Claude_Monet_-_Poppy_Field_-_Google_Art_Project.jpg)。

实际尺寸为 960 × 732，190033 字节。SHA-256 为 `245f34c2a6fd1c6b05e68046d5bcf608b62f16e037c72c9e40d47684198a526e`。

Commons 将作品标注为 public domain，将图像说明为二维公有领域作品的忠实摄影复制品，并标有 Public Domain Mark 1.0。页面同时说明其他司法辖区可能对复制品再利用有所限制。此处保留作者、馆藏及来源，不主张对原画拥有新的版权，也不将其归入项目代码许可。

## 文件与使用边界

四个下载文件合计 367891 字节，不含本说明。它们是本地原型素材，不代表移动 release 已采用这些资源，也不代表达到移动端体积预算。页面应使用本地路径加载，离线无需联系字体 CDN 或 Wikimedia。以上四项均来自所列来源。

## 小毛日签

美术基准为内置 imagegen 生成后由用户选定的水彩四联画 `poetry.png`，1536 × 1024。应用内嵌等尺寸的 `poetry.webp`，每张 3∶2 横画。四个场景为云鲸、金鸟、共月和纸船。日签共用 `../daily.js` 中的一条图文记录。出处、选句和原始提示词见[小毛创作手册](../../docs/xiaomao.md)。原稿、图文与示例模板独立管理。
