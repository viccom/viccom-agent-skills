# 站点获取、发布与同步运维要点

## 一、如何拿到已有站点（纯静态无数据库，全部文件即站点）

按优先级依次尝试：

1. **本地已有克隆/副本**：先 `git status` 确认干净，再 `git pull`。
2. **GitHub 仓库**：`git clone https://github.com/<owner>/<repo>.git`。仓库不确定时 `gh repo list --limit 30` 查找，或问用户。**站点文件 = 仓库内容**（GitHub Pages 仓库就是站点本身）。
3. **只有线上 URL**（如仅剩 WorkBuddy 分享链接）：
   - 先抓 `<url>/site-manifest.json`（WorkBuddy 链接须带 `?sharecode=...`）拿到文章清单；
   - 再逐页抓 HTML（首页、分类、归档、每篇文章）与 CSS/图片，按原相对路径落盘；
   - 镜像完成后必须跑 `site_tools.mjs check` 全量自检，确认无断链再继续。

## 二、发布到 GitHub Pages

1. 仓库：用户站点 `<user>/<user>.github.io`（根路径访问）或项目页仓库。分支名以 `git branch` 实际为准（可能是 `master`，不要假设 `main`）。
2. **CNAME 检查**：仓库根的 `CNAME` 指向失效域名时，所有 `username.github.io/*` 会 301 到失效域而 404。发现失效 CNAME 先报告用户，获明确同意后删除。
3. 推送后轮询：`gh api repos/<owner>/<repo>/pages --jq '.status'`，直到 `built`（约 30~60 秒）；`building` 期间访问会拿到旧版或 404，属正常。
4. 验证：`curl -s -o /dev/null -w '%{http_code}'` 逐页检查首页、分类、归档、每篇文章、CSS、图片、manifest 均 200，并 grep 关键内容确认新版生效。用户看到旧内容时提示 Ctrl+F5 强刷缓存。

## 三、发布到 WorkBuddy 分享链接（两段式，缺一段必 403）

背景：WorkBuddy 静态托管下，**不带 `?sharecode=` 的本地 href/src 一律 403**。

1. 第一段：对**站点原目录**（干净、无 sharecode）调用部署工具，参数 `language="static"`、`entryHtml="index.html"`、`domainPrefix`（5-32 位英文短 slug）、本轮明确要求发布时 `userAskedToPublish=true`。从返回 `shareLink` 提取 `sharecode`。
2. 第二段：`node <skill_dir>/tools/site_tools.mjs publish-copy <site_dir> <publish_dir> <sharecode>` 生成副本（自动给所有本地链接追加 sharecode），再对副本目录重新部署。
3. 之后每次更新：先改站点原目录 → 自检 → `publish-copy` 重新生成副本 → 对副本重新部署。GitHub 用原目录，WorkBuddy 用副本，两份内容一致仅链接参数不同。

### 地址漂移（实测踩坑，必读）

- WorkBuddy **按发布目录定位应用**：同一账户换会话、换目录发布会新建应用，域名（可能加数字后缀）与 sharecode 都会变，旧链接不会自动续用。
- 每次部署以**本次返回的 `shareLink` 为准**。若 sharecode 与 manifest 记录不同：① 用新 sharecode 重新 `publish-copy` → ② 重新部署副本（同目录重部署链接不变）→ ③ 更新 `site-manifest.json` 的 `canonical.workbuddy` 并推送 GitHub。三处（manifest/GitHub/线上副本）保持一致。
- 旧应用残留且内容过期时，提示用户在「设置—数据管理—应用」自行下线；未经明确同意不代删。

### 验证注意（假 403 陷阱）

- 资源 URL 必须是「路径在 `?` 前」：`https://<host>/<path>?sharecode=<SC>`。路径拼到 query 之后会返回标题为「链接不完整」的 403 页——是 URL 拼写错误，不是站点故障。
- 重部署后可能有数十秒传播延迟：全量 403 时先用单页正确 URL 复测数次，连续多次 200 才算稳定。

4. 验证：带 sharecode 访问首页/文章页/CSS 均 200；首页 grep 到 `var LIMIT` 确认新版生效。
5. 复用既有应用发布时链接不变；成功后加粗提示「**前往「设置—数据管理—应用」中管理**」。

## 四、环境前置条件与降级矩阵

| 条件 | 缺失时的降级 |
|---|---|
| `gh` CLI 未安装/未登录 | 不做 GitHub 发布；交付本地站点 + 提示安装 `gh` 并 `gh auth login` |
| `git` 不可用 | 无法 clone/pull；若用户本地已有完整副本可直接在其上工作，否则如实说明无法获取远端 |
| Node < 18 或无 Node | 跳过脚本机检，按 qa-checklist.md 人工逐项自检（断链清单逐个核对） |
| 无 WorkBuddy 部署工具（其他 Agent 环境） | 跳过 WorkBuddy 分享，只交付 GitHub/本地，并如实告知该环节未执行 |
| 网络不可达 github.com | 暂停发布环节，本地交付并说明 |

## 五、红线

- 未收到明确发布指令，不推送 GitHub、不更新 WorkBuddy 链接；发布同意不跨轮次。
- 不擅自删除或覆盖用户已有站点内容与配置（含 CNAME）；清空仓库/清历史属高危操作，必须逐项确认。
- 始终以已认可版式为基准；不引入生成器压平章节结构。
- 发布失败如实报告，不伪造链接，不静默降级。
