# 自检自查清单（每次改稿/发布前执行）

## 1. 机检（Node ≥ 18 时必跑）

```
node <skill_dir>/tools/site_tools.mjs check <site_dir>
```

自动覆盖：本地 href/src 断链、site-manifest.json 与文章页/分类页一致性（含计数、日期倒序）、首页展示集合与 homeLimit 一致。**0 错误才继续**；有错误先修复再跑。

发布副本生成后再对副本跑一次 `check`，确认 sharecode 改写未破坏链接。

## 2. 内容一致性（人工，逐段）

- 整编稿（`articles/<slug>.md`）与页面正文逐段核对：段落数一致、核心正文 0 遗漏 0 改写。
- 文章页三处章节条目一致：`.toc-cards`、`.mobile-nav`、侧栏 nav，且锚点 `#sec-N` 与章节 id 对应。
- 核心结论卡片、章节编号、封面 meta（作者/日期/时长）齐全。
- 清洗段落数与原文一致（只删运营噪音，不删正文）。

## 3. 版式实测（无头浏览器，两种视口）

启动：`chrome --headless --remote-debugging-port=9222`，用 CDP `Emulation.setDeviceMetricsOverride` 设 1440×900 与 375×667，`Runtime.evaluate` 执行 `getBoundingClientRect()` 测量：

| 检查项 | 期望（1440px） | 期望（375px） |
|---|---|---|
| 站点头/主容器/页脚宽度 | 1080，左边界一致 | 全宽，左右 20px |
| 文章正文栏 | 720 居中 | 全宽减 40px |
| 各页面容器左边界 | 完全一致（含滚动条占位） | 完全一致 |

重点回归：改过 CSS 后所有页面宽度必须互相一致；`scrollbar-gutter: stable` 未丢失。

## 4. 功能走查

- 首页轮播：箭头/圆点/自动播放（无 banner 时页面不报错）。
- 分类/归档：筛选条点击切换分组；每组超过 20 行出现「显示更多」，点击后展开。
- 文章页：目录锚点跳转、进度条、手机端横滑章节标签。
- 首页卡片数 = min(文章总数, homeLimit)；被挤出首页的旧文章在分类/归档仍可见。

## 5. 发布后验证

- GitHub Pages：状态 `built` 后逐页 curl HTTP 200 + grep 关键内容（首页 `var LIMIT`、文章标题、manifest 的 `homeLimit`）。
- WorkBuddy：带 sharecode 访问首页/文章页/CSS 均 200；不带 sharecode 的资源 403 属预期（页面内链接已带参）。
  - 资源 URL 必须是「路径在 `?` 前」的形式；路径拼到 query 之后会得到标题为「链接不完整」的 403 页，属 URL 拼写错误，不是站点故障。
  - 重部署后可能有数十秒传播延迟，全量 403 时先用单页正确 URL 复测数次再下结论。
  - sharecode 与 manifest 记录不一致时，以本次部署返回的 `shareLink` 为准，并按 site-operations.md「地址漂移」一节同步三处。
- 新会话可用 `site-manifest.json` 快速核对线上文章清单与本地一致。
