# 本机技能路由快照（示例模板）

> 本机专用，不属于可移植包。复制为 `~/.claude/skill-routing.md`，按实际安装填写。
> Claude Code 只自动发现 `~/.claude/skills/<name>/SKILL.md`、项目 `.claude/skills/`、插件技能（`plugin:skill`）与 `--add-dir` 目录；`~/.agents/skills/` 等其他根**不会**自动加载，需要软链/复制到 `~/.claude/skills/`（用 `ln` 前确认目标机支持软链，Windows 未开开发者模式时用 `cp -r`）。
> 具体可用技能以运行时 Skills 元数据为准；新增/删除后更新本文件与 `machine-profile.md`。
> `CLAUDE.md` §4/§8 只放路由原则，常用族指向这里；这里没写的以运行时元数据为准。

## 语言 / 框架

| 语言/框架 | 已安装路由 | 备注 |
|---|---|---|
| Rust | `<rust-skills, rust-best-practices, rust-router, ...>` | `<scope/limits>` |
| Python | `<modern-python, ruff, ...>` | `<scope/limits>` |
| Go | `<golang-*>` | `<scope/limits>` |
| Node/TS | `<node, typescript-magician, ...>` | `<scope/limits>` |
| Vue | `<vue, pinia, vitest, vite, unocss, ...>` | `<scope/limits>` |
| 桌面 | `<tauri-v2, ...>` | `<scope/limits>` |
| Java/Spring | `<spring-*, java-*, ... 或 "未安装">` | 未安装就写明，不硬套 |

- 技能未覆盖：退回项目约定 + 官方文档，不硬套不存在的技能。
- 不硬编码技能目录：本表是快照，运行时元数据优先。

## 研发流程

| 场景 | 优先 Skill | 备注 |
|---|---|---|
| bug / 测试失败 | `<systematic-debugging>` | 先根因再修复 |
| 声称完成前 | `<verification-before-completion>` | 对应 `CLAUDE.md` §5 完成与验证 |
| 多步计划 | `<writing-plans>` | 跨会话执行用 `<executing-plans>` |
| 功能/修复 | `<test-driven-development>` | 测试先行 |
| 代码审查 | `<code-reviewer, requesting-code-review, receiving-code-review>` | |
| 分支收尾 | `<finishing-a-development-branch, using-git-worktrees>` | |

## 前端 / UI

同一轮只选一个“设计方向”技能；按任务选一个主技能，其余只做审计/查询。

| 场景 | 优先 Skill | 备注 |
|---|---|---|
| 新建/重设计整页 | `<frontend-design / hallmark>` | 方向与文案 |
| 已有产品界面自检 | `<design-taste-frontend>` | 浏览器量测/截图 |
| UI 合规审计 | `<web-design-guidelines>` | 输出 `file:line` |
| 设计知识库 | `<ui-ux-pro-max>` | 建议不覆盖项目约束 |
| 设计 token | `<design-system>` | 硬编码扫描 |

## 运维 / 工具

| 场景 | 优先 Skill | 备注 |
|---|---|---|
| 1Panel | `<1panel-ops>` | 探测先行；破坏性操作先确认 |
| 文档/办公 | `<officecli 或官方插件技能>` | — |

## 联网检索

| 场景 | 走哪条路 |
|---|---|
| 通用事实/新闻/文档查询 | 内置 `WebSearch` / `WebFetch` |
| 学术/代码/安全/金融等垂直检索、批量查询、网页正文提取 | `<anysearch 等 MCP，按本机配置填写>` |
| 平台专有内容 | `<agent-reach 等技能，按本机安装填写>` |
