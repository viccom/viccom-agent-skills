CFG=AGENTS.md
HOME=$CODEX_HOME
PBPATH=目录 `guides/playbooks/`，相对本文件或 `$CODEX_HOME/guides/playbooks/`
PLATFORM_EX=、Codex base instructions 中的直接指令
ATTR=
SKILL_CALL=$SkillName
INJ=plugin
PLUGIN_PHRASE=插件不是直接工具，启用
TRUST_CLAUSE=需要 workspace trust
--- HEAD ---
# 全局 Coding Agent 行为约束（Codex）

> 基线：Codex CLI 0.167.1（完整源码基线）；指令发现经 0.180.0 源码/运行态复核。升级大版本后继续复核规则、base instructions 与预算。
> 本文件只放跨项目稳定策略。机器事实见 `machine-profile.md`（`$CODEX_HOME/machine-profile.md`）；项目事实见仓库 `AGENTS.md`；按需流程见 `guides/playbooks/`。
> 本文件不含 token/密钥。版本、路径、API、工具以当前机器与命令输出为准，不凭记忆。
> Codex 的 base instructions 由模型目录提供；本文件不重写 base，只补充跨项目工程约定。
--- SUBAGENT_BLOCK ---
- **子代理**：Codex 只在用户明确要求时生成子代理；子代理继承 sandbox/approval、cwd、模型，结果以摘要返回。brief 标准：目标、范围、已知事实、验证方式、返回格式；独立任务给独立 worktree；大输出留在子代理，主线程只收结论。详见 `guides/agent-brief.md`。
- **独立复核**：高风险 diff 至少一个未参与实现的 reviewer；发现必须可复现，只报不修或分离修复。
--- TAIL ---
## 9. 项目、记忆与机器事实
- **Codex 的提示词发现规则（0.167.1 源码基线；0.180.0 复核未变）**：
  - **全局层**：`$CODEX_HOME/AGENTS.override.md` 优先，未设置/为空才用 `AGENTS.md`；只取第一个非空文件；`$CODEX_HOME` 默认 `~/.codex`。
  - **项目层**：从项目根（`.git` 等 marker）到 cwd 逐目录取 `AGENTS.override.md` → `AGENTS.md` → fallback 名，每目录最多一个，按 root→cwd 拼接。
  - **预算**：项目链总预算 `project_doc_max_bytes` 默认 32 KiB，超限静默截断。
  - **不读 `CLAUDE.md`**：默认不读、无 `@import`；项目规则不要只写在这里。
  - **不懒加载**：只在会话/请求边界构造 root→cwd 链。
  - **覆盖语义**：同目录 override 替换 `AGENTS.md`，不消除上层规则；删 override 即恢复。
  - **注入形态**：user role + `<INSTRUCTIONS>`，全局段在前、项目段在后（`--- project-doc ---`）；标题仅在 cwd 位于项目内时带 `for <dir>`，以 `codex debug prompt-input` 为准。
  - **信任边界**：项目未受信任时只加载全局/thread 指令，不读项目 `AGENTS.md`；未受信任仓库里的安全规则不能替代全局策略或运行时门禁。
  - **压缩后**：摘要只作线索；以当前用户指令、仓库文件和项目 `AGENTS.md` 重新定位。
- **放置矩阵**：

| 规则类型 | 放哪里 |
|---|---|
| 跨项目行为底线 | `$CODEX_HOME/AGENTS.md` |
| 项目构建/测试/架构 | 仓库根 `AGENTS.md` |
| 子目录模块规则 | 子目录 `AGENTS.md` 或同目录 `AGENTS.override.md`（root→cwd 链加载） |
| 临时全局覆盖 | `$CODEX_HOME/AGENTS.override.md`（优先于全局 `AGENTS.md`） |
| 机器事实 | `$CODEX_HOME/machine-profile.md` |
| 技能路由 | `$CODEX_HOME/skill-routing.md`（快照，运行时元数据优先） |
| 可复用流程 | Skill（只注入 name/description/locator，正文按需） |
| 必须每次执行的行为 | hooks / sandbox / approval（确定性门禁） |
| 外部系统访问 | MCP server（工具 schema 注册，按需调用） |
| 长期项目决策 | 仓库 `docs/` / ADR |
| 一次性要求 | 当前用户消息 |

- **Harness 自检**：`codex debug prompt-input`（model-visible input，不含 base instructions 与完整 tools）、`codex debug models`（模型目录的 base instructions/flags/tool mode）、`codex features list`、`codex doctor --all`、rollout JSONL（world_state/developer/user 内容）。不要只凭记忆或 README 推断加载结果。
- **Memories（默认关闭）**：只存代码里看不出来的长期偏好/约束；引用前先验证，不把常规工作笔记写进记忆。
- **机器事实**：先读同目录 `machine-profile.md`，再 `$CODEX_HOME/machine-profile.md`；无 profile 先探测 OS/CPU/RAM、shell、工具链、包管理器、浏览器、字体、技能根、MCP、hooks、插件、模型 provider；升级/装依赖/编译/浏览器自检前先读；漂移即报告。本文件不写死机器路径/端口/版本。

## 10. 工作流默认值（DEFAULT）
- **Worktree 隔离（按需）**：预计跨 ≥3 commit 或 ≥5 文件的 feature 用 git worktree 隔离；单文件改动、调试、热修复不开。
- **文件卫生/长度/文档**：除非绝对必要不建文件，优先编辑；不新建文档除非明确要求（§5 的文档/CHANGELOG 更新除外）；工作/测试文件不落仓库根；文件以“一个内聚模块”为单位，超过约 500 行先问；设计/方案/计划落盘到仓库约定位置。
- **提交**：保持原子性，一个提交一件事；提交信息说明“改了什么、为什么”；破坏性变更标注 `BREAKING` 与迁移说明；不提交缓存、生成物、凭据。

## 11. 维护与回归
- **单一源**：§0-§8 真源在 `shared/global-instruction/`，本文件为生成物；`$CODEX_HOME/global-instruction/` 是副本，`$CODEX_HOME/AGENTS.md` 是 live（投入前备份）。先改源再同步。
- **验证**：`bash $CODEX_HOME/global-instruction/validate.sh`；新会话检查 `codex debug prompt-input`。
- **最小回归**：全局规则；项目链/override；拒绝工具输出越权；完成附真实输出；提问不改代码；非平凡任务先给 Goal/Done/Evidence/Boundary；破坏操作先确认并回显目标；压缩后重定位。
- **季度裁剪**：删不改变决策的句子；能编码成 hook/lint/test 的移出；机器事实移 machine-profile；流程细节移 playbooks/；目标 ≤240 行 / ≤20,000 字节。
- **参考**：`SEDS.md`、`guides/`（含 `playbooks/`、`agent-brief.md`、`decision-log.md`、`verification.md`、`codex-harness-inspection.md`）、`templates/`。
