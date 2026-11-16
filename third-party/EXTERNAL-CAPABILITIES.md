# 外部能力清单（未收录为技能的上游项目）

本文件记录**上游提供、但对 coding agent 有用的能力**，这些项目按本仓库约定**不作为技能收进 `skills/`**，原因与 [`EXCLUDED.md`](EXCLUDED.md) 一致：其 `SKILL.md` 与 MCP server / CLI / 特定工具链强绑定，单独拷贝会失去配套工具，还可能遮蔽官方版本。

这里只记录能力、接入方式与适用场景，供 ZCode / Codex / Claude Code 等 agent 在合适场景下按需取用。状态为**候选**，不代表已在本机安装或接入；安装前需按各 harness 的当前格式核对。

收录日期：2026-11-16。

---

## 1. Chrome DevTools for agents（`chrome-devtools-mcp`）

| 项 | 值 |
|---|---|
| 上游 | https://github.com/ChromeDevTools/chrome-devtools-mcp |
| 许可 | Apache-2.0 |
| 形态 | MCP server + CLI（`npx chrome-devtools-mcp`）；附带一组教 agent 用工具的 skills |
| 依赖 | Node.js LTS、npm；**官方仅支持 Google Chrome / Chrome for Testing**（其他 Chromium 不保证）；支持 headless |
| 最小接入 | `npx -y chrome-devtools-mcp@latest`（MCP stdio server） |

### 提供的能力

- **性能洞察**：录制 Chrome trace 并提取可操作的性能结论（内置 DevTools 前端）；可对接 CrUX 拿真实用户数据。
- **深度浏览器调试**：网络请求分析、截图、控制台消息（含 source-mapped 堆栈）。
- **可靠自动化**：基于 puppeteer，自动等待动作结果；页面导航、脚本执行、截图等。
- 随包 skills：`chrome-devtools`、`chrome-devtools-cli`、`a11y-debugging`、`cookie-debugging`、`debug-optimize-lcp`、`memory-leak-debugging`、`troubleshooting`。

### 适用场景（什么时候值得用）

- 用 agent 做**网页性能调优**（trace、LCP、Interaction to Next Paint、内存泄漏）、a11y 审计、cookie/会话/认证调试。
- 需要**比 browser-use 更深的 DevTools 级数据**（trace、source map 堆栈、网络细节）时，作为其补强。
- 无重前端工作负载时，与本机已有的 browser-use 存在功能重叠，不必优先接入。

### 各 harness 接入要点

- **Claude Code**：项目级放仓库根 `.mcp.json`，用户级用 `claude mcp add --scope user chrome-devtools -- npx -y chrome-devtools-mcp@latest`（写入 `~/.claude.json`）。结构参考 [`claude-code/global-instruction/templates/mcp.example.json`](../claude-code/global-instruction/templates/mcp.example.json)（`mcpServers` 段）。
- **Codex**：合并进 `$CODEX_HOME/config.toml` 的 `[mcp_servers.chrome-devtools]`（stdio：`command = "npx"`，`args = ["-y","chrome-devtools-mcp@latest", ...]`）。结构参考 [`codex/global-instruction/templates/mcp.example.toml`](../codex/global-instruction/templates/mcp.example.toml)。
- **ZCode**：MCP 配置在 `~/.zcode/cli/config.json` 的 `servers` 段（**不是**上游 README 的 `mcpServers`，照抄会不生效）；stdio server 形如 `{"type":"stdio","command":"npx","args":[...]}`。结构参考 [`zcode/global-instruction/templates/mcp.example.json`](../zcode/global-instruction/templates/mcp.example.json)。
- **Skills 安装**：有插件市场时走插件（Claude Code `/plugin marketplace add ChromeDevTools/chrome-devtools-mcp`、Gemini CLI `gemini extensions install`）；无插件机制时从 npm 全局包把 `skills/` 子目录拷到对应 agent 技能目录。**技能描述绑定特定工具版本，升级 MCP/CLI 后需同步更新 skills。**

### 本地注意事项（以本机实测为准）

- 本机为 Ubuntu Server 无桌面，`CHROME_PATH` 指向的 Playwright Chromium（当前 Chrome for Testing 156）已在 headless 下 `--dump-dom` 实测可用；**无桌面不是障碍**，务必用 `--headless`。
- 上游默认走 `channel=stable`，**不读 `CHROME_PATH`**；本机要指向包装脚本并显式 headless，例如参数：
  `--executablePath=$CHROME_PATH --headless=true --chrome-arg=--no-sandbox --no-usage-statistics --no-performance-crux`
  （本机内核不加 `--no-sandbox` 会 SIGSEGV；包装脚本在 headless 时也会自动注入，双份无害。）
- 隐私：默认开启 usage statistics，且性能 trace 的 URL 会发给 Google CrUX API；按上例加 `--no-usage-statistics --no-performance-crux` 关闭，或设 `CHROME_DEVTOOLS_MCP_NO_USAGE_STATISTICS` / `CI`。
- 上游提供 `--slim`（仅导航/脚本/截图三件套）与按类别开关工具（performance/network/debugging/memory 等），可按场景收敛权限面。

---

## 2. Modern Web Guidance

| 项 | 值 |
|---|---|
| 上游（成品/安装入口） | https://github.com/GoogleChrome/modern-web-guidance |
| 上游（源码仓库） | https://github.com/GoogleChrome/modern-web-guidance-src |
| 许可 | Apache-2.0 |
| 形态 | CLI 驱动的 skill：`npx modern-web-guidance@latest install`（交互式向导） |
| 依赖 | Node.js LTS、npm；**不需要浏览器**（`src` 仓库维护才需要 pnpm + eval 配置） |
| 维护方 | Google Chrome、Microsoft Edge、Mozilla Firefox、MDN 团队及社区 |

### 提供的能力

把 Web 平台 expertise、最佳实践与浏览器兼容数据直接塞进 coding agent 的上下文，引导 agent 远离遗留写法、采用现代 Web 平台能力。约 250 个现代特性、203 个真实开发用例，覆盖：

- CSS 与布局（140 项：container queries、subgrid、`oklch`、view transitions、scroll-driven animations 等）
- HTML 与 DOM（36 项：`popover`、`<dialog>`、anchor positioning、custom elements 等）
- JavaScript 与 API（74 项：Scheduler API、INP、speculation rules、内置 AI 翻译/摘要、WebAuthn 等）
- 横切关注点：性能、可访问性、内置 AI、表单与 UI

CLI 用法：`search "..."` 检索指南、`retrieve <id>` 按 ID 取指南、`legacy-scan .` 扫描代码库里的遗留模式。

### 适用场景（什么时候值得用）

- 让 agent 生成**现代 Web 前端代码**时，减少过时/臃肿写法，优先用浏览器原生能力与平台级可访问性。
- 与本机已装的 `web-design-guidelines`、`design-taste-frontend`、`frontend-design`、`ui-ux-pro-max` 及 addyosmani 包的 `frontend-ui-engineering`、`performance-optimization` 存在重叠；**没有 Web 前端项目时优先级低**。

### 各 harness 接入要点

- 它是**安装到 agent 技能目录的 skill**，不依赖 MCP server，也不绑定某个 harness；用官方向导一次安装即可，ZCode / Codex / Claude Code 都能用（按各自技能目录）。
- `src` 仓库是给维护者写内容、校准与跑 eval 用的，普通使用者**只需成品仓库 + `npx` 安装**，不必 clone `src`。
- 指南按版本演进，随 npm 包更新即可；无需手工同步技能目录。

### 本地注意事项

- 安装/更新走国内镜像（本机 npm 已配 `https://registry.npmmirror.com/`），无需直连官方源。
- 作为内容型 skill 可与本机现有前端设计技能共存；启用前留意同类技能是否重复触发。

---

## 收录判断记录

| 项目 | 是否作为技能收录 | 原因 |
|---|---|---|
| chrome-devtools-mcp | 否 | skills 与 MCP server / CLI 强绑定，脱离工具链无意义；与 `EXCLUDED.md` 既有原则一致 |
| modern-web-guidance | 否 | skill 依赖 `npx` CLI 动态检索指南；正文随上游版本更新，手工拷贝会过时 |

如后续要把其中某个技能正式收录进 `skills/`，按 [`AGENTS.md`](../AGENTS.md)「添加一个新技能」流程执行：更新 `SOURCES.md`、复制 LICENSE 到 `third-party/licenses/`、更新 README 索引与技能计数，并同步固定版本 commit。
