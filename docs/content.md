# 日签怎样来到手机上

## 一早打开时

手机先用用户选择的 IANA 时区求公历日，再按时区名称查地区。例如巴黎与柏林的时钟往往相同，法国国庆日只属于法国日历。用户固定的地区优先。自动模式遇到未知设备时区可用系统地区兜底，手动选择的未知时区只显示普通日签。旅行时可以把假期留在家乡，把日期改成当地。没有 GPS 请求。

今日地区日历、个人当天事件、明日考试、特定日期的心情或日常偏好、手选天气或预报、固定排期依次尝试。命中多张时按公历日序号轮换。跨出覆盖年份保留普通图文，不推算未公布的放假安排。明日心情由本人填写，不分析心理状态。

- 中国大陆放假和补班按 [2026 年](../shared/upstream/cn-2026.json) 与 [2027 年](../shared/upstream/cn-2027.json) 引用的国务院通知校对。节气和传统节日来自历法计算，调休上班优先。[教育部公布的 2026 年全国统考](https://www.moe.gov.cn/jyb_xwfb/gzdt_gzdt/s5987/202606/t20260606_1438986.html)为 6 月 7 至 8 日，不代替各省延长科目安排。
- 美国按 [OPM 联邦雇员观察日](https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/)，GB 使用[英格兰及威尔士](https://www.gov.uk/bank-holidays.json)。其他地区来自 [Holidays](https://github.com/vacanza/holidays) 固定版本的全国级规则。节假日名称可能保留当地语言或英文，部分宗教日期为预估。时区无法区分同一标识下的省州或地区。
- 外文短诗见[底本](world-sources.md)。[世界文学](../content/world.json)逐条保存原文、原文语言、中文译文、英文、署名、原始网址、画面索引、朱印与排版。第 12 条与狄金森日签重复，只存档一次排期。原创、译写和引文分开标记。不得把未核对的网络语录署名给名家。

## 一句话和一幅画

春节这张题为「新春」。正文写「回家不用带好消息，你回来，就是好消息。」门前的脚印和灯笼接住这句话。题签只写主题，不加宜忌，也不叠第二段祝词。译诗留一行署名，点开详情核对原文、译文与来源。考试前夜和考试当天分开选句。提交前用 `npm test` 核对这两种场景，再按[小毛手册](xiaomao.md)检查最长文案。

## 字和画怎样对齐

[排字工具](../tools/ink.cjs)把中文正文映射到宽 1000、高 1540 的纸面。每张日签可携带一组 `ink`，`glyphs` 按原文顺序逐字记录字心 x、y、字号和字体编号。换行符不占位置，标点保留。0 为 DayNote，1 为 DayInk。`stamp` 记录朱印中心，`art` 记录插画中心横坐标、顶边与宽度，可略微出血。`credit` 是署名左侧中点。右上 x 640 起、y 430 以内留给日期。

正文与画面坐标分开保存，朗读、复制与翻译均按原句。旧目录及缺失坐标的记录仍能按自然阅读顺序显示。客户端不执行远程绘制脚本。公开目录更新只包含静态数据，不能改变个人备份结构。

## 内容如何更新

首版用版本控制管理结构化 JSON。每个客户端只读一份小于 1 MiB 的目录，图片随应用分发。普通日期依据 [picks](../content/picks.json) 的稳定编号取签。新增文字要明确排到日期上。现有手机通过设置里的手动更新读取 [main 上的目录](https://raw.githubusercontent.com/helloasv/FrameDate/main/shared/catalog.json)，失败保留旧版。联网请求会让服务方接触 IP 等连接信息。新插画仍需客户端发版。

GitHub 工作流每天计划于 03:17 UTC 拉取节假日与唐诗候选、重算全球日历，发现新版规则包会提示维护者。调度可能延迟。工作流只有读权限，候选七天后过期。新增名句与年度安排需要人工核对，手机不会直接读取未经审核的互联网文本。

```sh
npm ci --ignore-scripts
python -m pip install --only-binary=:all: -r tools/requirements.txt
python tools/regions.py
npm run sync
node tools/catalog.cjs --candidate
git diff --no-index shared/upstream/regions.json tmp/candidates/regions.json
```

在独立 Python 3.10+ 虚拟环境运行。比对候选与已审文件，复核官方公告、同名异文、署名和日期冲突。只将通过的对应文件放到 `shared/upstream/`。更新 `tools/catalog.cjs` 中的 edition，运行 `npm run catalog`、`npm test`、`npm run preview` 并验证手机端，再提交变更。上游调整规则时同步更新固定依赖、版本说明和测试。新增年份须同步扩展各数据入口、排期与断言。
