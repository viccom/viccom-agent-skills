---
name: article-to-blog-publisher
description: 将散落的 Markdown 文章（含微信公众号上下篇）整编为干净定稿，由 Agent 直接创作带首页、分类、归档与 manifest 的纯静态个人博客站点，每篇文章为 PC/手机自适应的响应式单页；支持增量更新已有站点并发布到 GitHub Pages 与 WorkBuddy 分享链接。适用于「把文章整理成阅读版」「做成个人博客」「给已有博客加新文章」「发布到 GitHub + WorkBuddy」「上下篇合并发布」等场景。
agent_created: true
---

# 文章整编与双端阅读博客发布

## 核心原则：站点零程序，Agent 负责一切创作

- 文章整编、加工、改善与 HTML 页面创作全部由 Agent 直接完成，**站点运行时不依赖任何生成器、构建脚本或程序**；输出目录只含 `.html`、`.css`、图片与可选 `feed.xml`。
- 例外：`tools/site_tools.mjs`（零依赖 Node ≥ 18）仅用于 Agent 侧的自检与发布副本准备，不随站点发布、不影响站点运行。
- `assets/` 提供已验证的 CSS 与 HTML 骨架，`references/` 提供规格与部署要点；Agent 按模板填充内容。

## Step 0 — 环境与前置条件检查（每次会话必做）

1. **工具环境探测**（缺什么走什么降级路径）：
   - `gh --version` + `gh auth status`：GitHub 发布必需。缺失 → 不做 GitHub 发布，交付本地站点并告知用户安装/登录。
   - `git --version`：获取/回传已有站点必需。
   - `node --version`（≥ 18）：运行自检脚本必需。缺失 → 按 `references/qa-checklist.md` 人工逐项自检。
   - WorkBuddy 专用工具（`workbuddy_sites_deploy`、`present_files`）：仅 WorkBuddy 环境可用。其他 Agent 环境没有这些工具 → 跳过 WorkBuddy 分享环节，只交付 GitHub/本地，并如实说明。
2. **确认发布落点**（涉及 GitHub 时）：目标仓库（用户站点 `<user>/<user>.github.io` / 项目页 / 子目录）、分支名（以 `git branch` 实际输出为准，**不要假设是 main**，实际可能是 master）。
3. **发布意图**：本轮未明确要求「发布 / 上线 / 同步到线上」时，只产出本地文件并预览，末尾询问是否发布。发布同意不跨轮次延续。

## Step 1 — 获取站点现状（已有站点必做，不许凭记忆假设）

按优先级依次尝试，成功即止：

1. **本地已有克隆/副本** → `git pull` 更新到最新（先 `git status` 确认干净）。
2. **无本地副本** → `git clone https://github.com/<owner>/<repo>.git`。
3. **仅有线上 URL、无仓库访问权** → 抓取线上 `site-manifest.json` 获得文章清单与限制参数，再逐页抓取 HTML/CSS/图片镜像到本地（WorkBuddy 链接所有资源须带 `?sharecode=...`）。镜像后必须全量自检。

然后**先读根目录 `site-manifest.json`**：文章清单（slug/标题/日期/分类/时长）、分类与计数、`homeLimit`/`listLimit`、线上地址。它是站点现状的唯一事实源。

新站点（首次建站）跳过本步，按 Step 4 从模板创建，并同步创建 `site-manifest.json`。

## Step 2 — 确认输入与整编文章

- 收集文章路径、站点标题与简介、分类方案、作者。
- 识别上下篇（文件名含「（上）/（下）」或 `(上)/(下)`），合并为单篇：上篇在前、下篇在后，去掉下篇重复标题与衔接语。
- 只剔除与核心思想无关的文字：公众号发布元信息、编者导语、「上篇完 / 全文完」「点个关注 / 扫码关注」等运营引导；系列文章的跨篇预告可删。
- **核心正文一字不改、不改写、不删减**，仅规范不间断空格；逐段核对清洗前后段落数一致。
- 按核心思想结构化呈现（不新增观点）：核心结论进结论卡片，对照内容用表格，分角色建议成对展示，章节标题配锚点目录。
- 排版参数见 `references/typography-and-layout.md`。
- **外部资料为 Markdown 导出（含内嵌 base64 图片）时**：先按 `references/external-material.md` 提取图片与干净正文，逐张分类图片（公众号装饰/二维码/推荐阅读删，题图与正文配图保留到 `posts/<slug>/images/`），嵌入用 `<figure class="figure">` + 图源标注；发布前按该文档第五节做逐段一致性核对。

## Step 3 — 直接创作 / 增量更新静态站点

目录结构：

```
<site_dir>/
├── index.html                 # 首页：Banner 轮播 + 最新文章（脚本 LIMIT = site.homeLimit，只显示最新 N 篇）
├── categories.html            # 分类：筛选条 + 分组列表（每组默认 20 行 + 「显示更多」）
├── archives.html              # 归档：年份筛选 + 按月分组（每组默认 20 行 + 「显示更多」）
├── site-manifest.json         # 站点现状事实源（模板见 assets/templates/site-manifest.json）
├── feed.xml                   # 可选 RSS 2.0
├── assets/                    # site.css（列表页）+ article.css（文章页）+ banner/
└── posts/<slug>/index.html    # 文章页：响应式单页，PC/手机同一文件自适应
```

- 模板：`assets/templates/index.html`、`list-page.html`、`article.html`、`site-manifest.json`。复制 CSS 原样使用。
- **文章页是响应式单页**（侧栏目录 + 横滑章节标签 + 进度条），不拆 desktop/mobile 双版本、不用 JS 自动跳转入口（跳转入口在部分预览环境不生效，已踩坑）。
- 每章一个 `<section class="chapter" id="sec-N">`，禁止把全文压成一个 section；`.toc-cards`/`.mobile-nav`/侧栏三处章节条目一致。
- 路径：根级页面引 `assets/...`；`posts/<slug>/` 下用 `../../`。
- **新增文章时四处同步**：`index.html`（卡片插最前，超出 homeLimit 的旧卡片从首页移除）、`categories.html`（对应分组 + 计数）、`archives.html`（年份/月份分组 + 计数）、`site-manifest.json`（posts 顶部插入 + categories 计数）。
- **可扩展性纪律**（防上千文章无限滚动）：列表页顶层只放筛选条，每次只显示一个分组，每组默认 `LIMIT = 20` 行，超出靠「显示更多」；归档组内按月分组。

## Step 4 — 自检自查（机检 + 人工，两道都要过）

1. **机检**：`node <skill_dir>/tools/site_tools.mjs check <site_dir>`
   自动检查：本地 href/src 断链、manifest 与文章页/分类页一致性、首页展示集合与 homeLimit 一致、manifest 日期倒序。0 错误才继续。
2. **人工**（见 `references/qa-checklist.md`）：整编稿与页面正文逐段一致；1440px 与 375px 两种视口宽度实测一致；预览确认。
3. `present_files` 打开 `<site_dir>/index.html` 供用户预览，等待确认或发布指令。

## Step 5 — 发布到 GitHub Pages

1. 确认仓库与分支（Step 0 已探明）；站点文件同步到仓库工作区后 `git add -A && git commit && git push`。
2. 检查仓库根有无 `CNAME`：域名失效会导致所有 `username.github.io/*` 301 到失效域而 404。删除 CNAME 须用户明确同意。
3. 轮询 `gh api repos/<owner>/<repo>/pages --jq '.status'` 直到 `built`（约 30~60 秒）。
4. 逐页 curl 验证 HTTP 200 与关键内容（首页、分类、归档、每篇文章、CSS、图片、manifest）。
5. 详见 `references/site-operations.md`；若用户提出改用 Hugo/Hexo/Zola 等成熟博客框架，迁移要点见 `references/open-source-options.md`。

## Step 6 — 发布到 WorkBuddy 分享链接（仅 WorkBuddy 环境，且本轮明确要求）

**两段式，必须做全，否则线上资源 403：**

1. 第一段：对站点目录调用部署（`language="static"`、`entryHtml="index.html"`、`domainPrefix` 为英文短 slug、`userAskedToPublish=true`），从返回的 `shareLink` 提取 `sharecode` 参数。
2. 第二段：`node <skill_dir>/tools/site_tools.mjs publish-copy <site_dir> <publish_dir> <sharecode>` 生成副本（所有本地 href/src 追加 sharecode），再对副本目录重新部署。

**地址漂移规则（重要，已实测踩坑）：**

- WorkBuddy 按发布目录定位应用：**同一账户换一个会话、换一个目录发布，就会新建应用**——域名（可能加数字后缀）与 `sharecode` 都会变，旧链接不会自动续用。不要假设既有 `site.canonical.workbuddy` 里的地址仍然有效。
- 每次部署以**本次返回的 `shareLink` 为准**：若 sharecode 与 manifest 里记录的不同，必须 ① `publish-copy` 改用**新 sharecode** 重新生成副本 → ② 对副本目录重新部署（同目录重部署链接不变）→ ③ 更新 `site-manifest.json` 的 `canonical.workbuddy` 并推送 GitHub，保持三处一致（manifest = GitHub = 线上副本）。
- 旧应用若因此残留且内容过期：提示用户前往「设置—数据管理—应用」自行下线；未经用户明确同意不代删。

**验证注意（假 403 陷阱）：**

- 资源 URL 必须是「路径在 `?` 前」的形式：`https://<host>/<path>?sharecode=<SC>`。把路径拼到 query 之后（如 `...?sharecode=X/posts/...`）会得到标题为**「链接不完整」**的 403 页——这是 URL 拼写错误，不是站点故障，先修 URL 再下结论。
- 重部署后可能有数十秒传播延迟：全量 403 时，先用单页正确 URL 复测数次（连续多次 200 才算稳定），不要误判为发布失败。

3. 验证：带 sharecode 与不带 sharecode 各访问一次首页/文章页/CSS，确认带参全部 200。
4. 成功后展示 `shareLink`，并加粗提示「**前往「设置—数据管理—应用」中管理**」。

## Step 7 — 汇报

给出线上链接、文章与分类数量、本地目录路径、本次改动摘要；提示后续改稿流程（改静态 HTML → 自检 → 推送，无需构建）。

## Guardrails

- 站点零程序；`tools/` 脚本只用于 Agent 侧自检与发布副本，不进入站点运行时。
- 不改写、不删减核心正文；对外发布、删除 CNAME、覆盖线上链接等动作须本轮明确同意。
- 新会话接手已有站点时，先 `git pull`/clone 并读 `site-manifest.json`，禁止凭记忆假设站点现状。
- 版式以 `assets/` 已验证基线为准，禁止引入生成器压平章节结构导致版式降级。
- WorkBuddy 线上地址以最近一次部署返回的 `shareLink` 为准；manifest canonical、GitHub、线上副本三处必须同步，禁止假设旧地址/sharecode 继续有效。
- 发布失败如实报告原因，不伪造链接，不静默降级。
