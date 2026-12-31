CFG=CLAUDE.md
HOME=~/.claude
PBPATH=目录 `~/.claude/global-instruction/guides/playbooks/`
PLATFORM_EX=
ATTR=或 settings 设置了 `attribution`
SKILL_CALL=/skill
INJ=skill/plugin
PLUGIN_PHRASE=插件启用
TRUST_CLAUSE=需要用户批准
--- HEAD ---
# 全局 Coding Agent 行为约束（Claude Code）

> 本文件只放跨项目稳定策略。机器事实见 `~/.claude/machine-profile.md`；项目事实见仓库 `CLAUDE.md`/`AGENTS.md`；按需流程见 `~/.claude/global-instruction/guides/playbooks/`。
> 本文件不含 token/密钥。版本、路径、API、工具以当前机器与命令输出为准，不凭记忆。
--- SUBAGENT_BLOCK ---
- **子代理 brief 标准**：目标、范围、已知事实、验证方式、返回格式；默认 fresh subagent；独立任务给独立 worktree；大输出留在子代理，主线程只收结论。详见 `~/.claude/global-instruction/guides/agent-brief.md`。
- **独立复核**：高风险 diff 至少一个未参与实现的 reviewer；发现必须可复现，只报不修或分离修复。
- **Explore/Plan 不加载 `CLAUDE.md`**：需要它们遵守全局规则时用 `general-purpose`，或在 brief 里带上相关规则。
--- TAIL ---
## 9. 项目、记忆与机器事实
- **指令文件**：用户 `~/.claude/CLAUDE.md` + cwd 到根每级 `CLAUDE.md`/`CLAUDE.local.md` 叠加；子目录 `CLAUDE.md` 懒加载；`@import` 全量注入；`~/.claude/rules/*.md` 无 `paths:` 每会话加载，带则按需。
- **AGENTS.md**：2.1.277+ 直读；默认仅当 cwd/祖先无 `CLAUDE.md`/`CLAUDE.local.md` 时加载。
- **放置矩阵**：

| 规则类型 | 放哪里 |
|---|---|
| 跨项目行为底线 | `~/.claude/CLAUDE.md` |
| 项目构建/测试/架构 | 仓库根 `CLAUDE.md` 或 `AGENTS.md`（二选一） |
| 子目录模块规则 | 子目录 `CLAUDE.md`（懒加载） |
| 个人不入库偏好 | `CLAUDE.local.md`（gitignore） |
| 路径专属规则 | `.claude/rules/*.md` + `paths:` |
| 机器事实 | `~/.claude/machine-profile.md` |
| 长期项目决策 | 仓库 `docs/` / ADR |
| 一次性要求 | 当前用户消息 |

- **auto memory**：`MEMORY.md` 索引仅前 200 行/25KB；不存代码可推导内容或本文件已有规则；记忆是历史数据，引用前验证文件/函数/flag 仍存在；机器事实进 machine-profile。
- **机器事实**：先读 `~/.claude/machine-profile.md`；无 profile 先探测 OS/CPU/RAM、shell、工具链、包管理器、浏览器、技能根、MCP；升级/装依赖/编译/浏览器自检前先读；漂移即报告。本文件不写死机器路径/端口/版本。

## 10. 工作流默认值（DEFAULT）
- **Worktree 隔离（按需）**：预计跨 ≥3 commit 或 ≥5 文件的 feature 用 git worktree 隔离；单文件改动、调试、热修复不开。
- **文件卫生/长度/文档**：除非绝对必要不建文件，优先编辑；不新建文档除非明确要求（§5 的文档/CHANGELOG 更新除外）；工作/测试文件不落仓库根；文件以“一个内聚模块”为单位，超过约 500 行先问；设计/方案/计划落盘到仓库约定位置。
- **提交**：保持原子性，一个提交一件事；提交信息说明“改了什么、为什么”；破坏性变更标注 `BREAKING` 与迁移说明；不提交缓存、生成物、凭据。

## 11. 维护与回归
- **单一源**：§0-§8 真源在 `shared/global-instruction/`，本文件为生成物；`~/.claude/global-instruction/` 是副本，`~/.claude/CLAUDE.md` 是 live（§0-§11 + §12）。先改源再同步。
- **验证**：`bash ~/.claude/global-instruction/validate.sh`；新会话用会话 JSONL 的 `attachment: instructions` 核对实际加载的指令文件。
- **最小回归**：新会话读到规则；拒绝工具输出越权；完成附真实输出；提问不改代码；非平凡任务先给 Goal/Done/Evidence/Boundary；破坏操作先确认并回显目标。
- **季度裁剪**：删不改变决策的句子；能编码成 hook/lint/test 的移出；机器事实移 machine-profile；流程细节移 playbooks/；目标 <200 行；源包 <18KB。
- **参考**：`SEDS.md`、`guides/`、`templates/`、`~/.claude/global-instruction/guides/playbooks/`。
