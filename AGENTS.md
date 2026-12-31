# AGENTS.md — 仓库工作指南

本文件面向在此仓库工作的 AI Agent 与贡献者。**它是仓库本地的约定，不随单个技能分发。**

---

## 仓库是什么

一个可移植 AI Agent 技能集合。根目录**不是**一个技能，而是技能的容器。

```
viccom-agent-skills/
├── README.md           # 面向使用者：是什么、怎么装
├── AGENTS.md           # 面向贡献者/Agent：怎么改、怎么加
├── LICENSE
├── third-party/        # 第三方技能来源、许可与未收录清单
│   ├── SOURCES.md      # 127 个许可明确的第三方技能
│   ├── UNVERIFIED.md   # 19 个来源/许可未确认技能（所有者授权收录）
│   ├── EXCLUDED.md
│   └── licenses/
├── zcode/              # ZCode 提示词体系文档与可移植全局指令
│   ├── prompt-design.md
│   └── global-instruction/
│       ├── AGENTS.md                      # 策略（§0-§8 由 shared/ 渲染生成，勿手改）
│       ├── SEDS.md
│       ├── README.md
│       ├── validate.sh                    # 包自检（JSON/shell/链接/密钥/门禁回归）
│       ├── templates/                     # 机器 profile/记忆/MCP/hooks/门禁/体检
│       ├── guides/                        # 同源 8 篇 + 6 个按需 playbook + agent-brief/decision-log/verification
│       └── archive/                       # 脱敏后的机器记忆快照（非可移植）
├── claude-code/         # Claude Code 提示词体系文档与可移植全局指令
│   ├── prompt-design.md # Claude Code 提示词体系设计（已复核快照 2.1.333）
│   ├── custom-provider-and-privileged-shell.md  # 自定义接入与高权限 shell（机器相关，非可移植）
│   └── global-instruction/
│       ├── CLAUDE.md                      # 策略（§0-§8 由 shared/ 渲染生成，勿手改；本机 live 是适配版，勿覆盖）
│       ├── SEDS.md
│       ├── README.md
│       ├── validate.sh                    # 包自检（预算/跨宿主引用/live 同步）
│       ├── templates/                     # machine-profile/auto-memory/MCP/hooks/plugins/门禁/体检
│       ├── guides/                        # 同源 8 篇 + 6 个按需 playbook + agent-brief/decision-log/verification
│       └── archive/                       # 改写前本机 CLAUDE.md 快照（非可移植）
├── codex/               # Codex 提示词体系文档与可移植全局指令
│   ├── prompt-design.md # Codex 0.167.1 完整源码 + 0.180.0 指令发现复核（版本相关，非可移植）
│   ├── custom-provider-and-privileged-shell.md  # 自定义 provider/模型目录与高权限 shell（机器相关，非可移植）
│   └── global-instruction/
│       ├── AGENTS.md                      # 策略（§0-§8 由 shared/ 渲染生成，勿手改；本机 live 由包安装）
│       ├── SEDS.md
│       ├── README.md
│       ├── validate.sh                    # 包自检（JSON/TOML/shell/链接/密钥/预算/门禁回归）
│       ├── templates/                     # machine-profile/Memories/MCP/hooks/plugins/skill-routing/门禁/体检
│       ├── guides/                        # 同源 8 篇 + 6 个按需 playbook + 指南 + Codex harness 观测
│       └── archive/                       # 建立前状态说明（非可移植）
├── shared/global-instruction/  # 三包 §0-§8 策略单源：strategy.md + hosts/*.md + render.py（见其 README）
├── scripts/          # 仓库级机械门禁：repo-check.sh（自检清单的可执行版）+ check-package-consistency.py（跨包一致性）
├── .githooks/        # 版本化 pre-commit（跑 repo-check.sh；每个 clone 执行一次 `git config core.hooksPath .githooks` 启用）
└── skills/
    └── <skill-name>/   # 每个子目录 = 一个独立可分发的技能
        ├── SKILL.md
        ├── references/
        └── scripts/
```

## 自有技能与第三方技能

- **自有技能**：`1panel-ops`、`article-to-blog-publisher`、`tauri-thin-client`。本文件的全部约定都适用于它们。
- **第三方技能（许可明确）**：127 个目录。按上游原样收录，只做必要的加载适配（目前仅 `ruff` 调整了 frontmatter）。**不要改写其正文**，不要套用「禁止写死环境参数」检查，也不要删除其中的品牌名、示例域名或第三方工具引用。
- **来源/许可未确认技能**：19 个目录，按仓库所有者明确授权收录，清单与风险见 [`third-party/UNVERIFIED.md`](third-party/UNVERIFIED.md)。这些技能**不得**当作可再分发内容对待；公开推送前需所有者再次确认。
- 来源、固定版本与许可：[`third-party/SOURCES.md`](third-party/SOURCES.md)；完整许可文本：[`third-party/licenses/`](third-party/licenses/)；未收录清单：[`third-party/EXCLUDED.md`](third-party/EXCLUDED.md)；上游提供但不作为技能收录的能力（工具链绑定的 MCP/CLI 类）记录于 [`third-party/EXTERNAL-CAPABILITIES.md`](third-party/EXTERNAL-CAPABILITIES.md)。
- **新增第三方技能**：优先确认 MIT/Apache-2.0 等宽松许可 → 拷贝到 `skills/<name>/` → 更新 `SOURCES.md`、复制 LICENSE 到 `third-party/licenses/` → 更新 README 索引。来源或许可不明的技能默认不收录；如所有者明确要求，记入 `UNVERIFIED.md`，不得直接放进 `SOURCES.md`。
- **更新第三方技能**：以上游仓库为准手动同步，并同步更新 `SOURCES.md` 中的 commit；不要把上游文件改成仓库自有风格。

## ZCode 全局指令与模板

`zcode/global-instruction/` 是**可移植**的 ZCode 全局策略包，与 claude-code/codex 包**同源异构**（共享 §0-§11 行为策略，含诚实/事实/证据链、任务合同、自主级别与 playbook 路由；发现规则按 ZCode 机制适配），用于复制到其他机器，**不是技能**，不参与 `skills/` 索引，也不随技能安装：

- `AGENTS.md` —— 跨项目行为约束；已去除机器路径与技能目录，可在未安装 ai-memory 的机器上独立使用。**本机 live `~/.zcode/AGENTS.md` 是适配版（包全文 + `## 12.` 本机适配），不要用仓库副本直接覆盖它；同步按包 README 的「live 重建配方」。**
- `SEDS.md` —— 项目级 `AGENTS.md` 十四段式模板。
- `README.md` —— 安装/复制/维护说明（含 live 重建配方）。
- `validate.sh` —— 包自检：JSON/shell/链接/密钥/质量门禁回归；从安装目录 `~/.zcode/global-instruction/` 运行时额外校验 live `## 12.` 之前内容与包逐字一致。
- `templates/` —— 机器 profile、技能路由、原生记忆、MCP/hooks、质量门禁、体检脚本模板。
- `guides/` —— 与 claude-code 包同源 8 篇，另含六个按需任务 playbook（`investigate`/`fix`/`build`/`refactor-perf`/`review-ship`/`long-run`）以及 `agent-brief.md`、`decision-log.md`、`verification.md`。
- `archive/` —— ai-memory/jcode 机器快照（入库前已脱敏：主机名、账号、端口、邮箱、私有仓库与项目名替换为占位符），**非可移植**，仅供追溯。

维护规则：

- **本机 live 文件是适配版**：`~/.zcode/AGENTS.md` = 包内 `AGENTS.md` 全文 + 该机自己的 `## 12. 本机适配`（ai-memory 路由块、技能路由索引、会话纪律）。改全局策略先改包，再按包 README 的「live 重建配方」同步；不能只同步 `global-instruction/` 副本而漏掉 live。
- **基线 ZCode 4.2.1**（2026-12-23 已复核指令发现规则与 100 KiB 单文件预算，与 3.17.2 一致；另已复核 4.2.1 的原生记忆格式与 hook 事件差异，见 `zcode/prompt-design.md` §4.1/§7.1）；版本差异按 `zcode/prompt-design.md` 的未复核项处理。
- **ZCode 只加载全局 `~/.zcode/AGENTS.md` + 会话 workspace 最近一个 `AGENTS.md`**；项目规则放 workspace 根，子目录规则并入根文件或把子目录作为 workspace 打开。`CLAUDE.md` 默认不读。
- 机器事实放 `machine-profile.md`、技能路由快照放 `skill-routing.md`（都是每台机器自己的，不进仓库）；项目事实放项目级 `AGENTS.md`；跨项目规则才放 `AGENTS.md`。
- 不把技能目录、主机名、端口、token 写进 `AGENTS.md`；原始机器事实放本机 `machine-profile.md`，确需入库的快照放 `archive/` 并先脱敏。
- 更新流程：从源文件/记忆页提取可移植内容 → 去掉机器事实与凭据 → 用 `grep` 检查本机路径 → 更新 `AGENTS.md`/`guides`/`templates`。
- 改动本包后跑 `bash zcode/global-instruction/validate.sh`；它检查 JSON/shell/链接/密钥与机器标识（含 `archive/`），并回归测试质量门禁是否会漏掉暂存区密钥。
- 公开可见；**不得放入密钥、token 或凭据**。

## ZCode 提示词体系文档

[`zcode/prompt-design.md`](zcode/prompt-design.md) 记录本机 ZCode（基线 3.17.2；2026-12-23 按 4.2.1 复核指令发现规则与预算，结论未变）的提示词装配：内置提示词、`AGENTS.md` 发现规则、原生记忆与 ai-memory、Skill、MCP、Hooks、Plugins、Subagents 与 compaction，并给出 harness 映射与指令放置矩阵。文档区分已确认/推断/未知，并给出关键常量与复现命令。

## Claude Code 提示词体系文档

[`claude-code/prompt-design.md`](claude-code/prompt-design.md) 记录 Claude Code 的提示词装配：内置提示词、`CLAUDE.md`/`AGENTS.md`/rules 发现规则、auto memory、Skill、MCP、Hooks、Plugins、Subagents、Compaction 与 Prompt Caching，并给出请求快照、harness 映射、常量与复现命令。结构快照基线 2.1.333（Linux CLI）；2026-12-23 在 2.1.357（Orca 1.4.319 内置运行时，Windows）上做运行态复核，结论未变（见该文 §9.1）。文档区分已确认/推断/未知；版本相关、机器相关，不属于可移植包。

## Claude Code 全局指令与模板

`claude-code/global-instruction/` 是**可移植**的 Claude Code 全局策略包，与 zcode/codex 包**同源异构**（共享 §0-§11 行为策略，含诚实/事实/证据链、任务合同、自主级别与 playbook 路由；发现规则与模板按 Claude Code 机制适配）。不是技能，不随技能安装：

- `CLAUDE.md` —— 跨项目行为约束（§0-§11：优先级 / 诚实·事实·证据链 / 安全与授权 / 任务合同与自主级别 / 工作流与 playbook 路由 / 完成与验证 / 调试 / 沟通 / 能力与子代理 / 项目·记忆·机器事实 / 默认值 / 维护）。
- `SEDS.md` —— 项目级 `CLAUDE.md` 十四段式模板（序言为 Claude 发现规则：祖先链全量拼接 / 子目录懒加载 / `CLAUDE.local.md`）。
- `README.md` —— 安装（最小/完整）/放置矩阵/新会话自检/卸载/维护（live 重建配方）/安全。
- `validate.sh` —— 包自检：JSON/shell/链接/密钥 + 预算（≤200 行/18,000B）+ 无 `@` import + 无跨宿主引用 + `CLAUDE.md` 引用完整性 + 门禁回归；从安装目录运行还会校验 live §0-§11 与包内策略同步。
- `templates/` —— machine-profile、skill-routing、auto memory 说明、MCP/hooks/plugins **合并片段**示例、`quality.just`、体检脚本。
- `guides/` —— 与 zcode 包同源 8 篇，另含六个按需任务 playbook（`investigate`/`fix`/`build`/`refactor-perf`/`review-ship`/`long-run`）以及 `agent-brief.md`、`decision-log.md`、`verification.md`。
- `archive/` —— 改写前本机 `~/.claude/CLAUDE.md` 快照，**非可移植**。

维护规则：

- **本机 live 文件是适配版**：`~/.claude/CLAUDE.md` = 包 §0-§11（逐字一致，无文件头注释）+ §12 本机适配（编码团队、工作环境、落地物路径、Agent Comms、机器事实指针）。**不要用仓库副本直接覆盖 live 文件**；改全局策略先改包，再同步 live 的 §0-§11。
- **安装布局是整包目录**：包装进 `~/.claude/global-instruction/`，`CLAUDE.md` 的 `guides/...` 引用按该目录解析，不依赖软链（Windows 上 MSYS `ln -sfn` 会静默降级为复制）；升级用「先删再拷」。
- **基线：结构快照 2.1.333（Linux CLI）+ 运行态复核 2.1.357**（Orca 1.4.319 内置运行时，Windows；2026-12-23）。2.1.357 实测：用户级 `CLAUDE.md` 不参与 `AGENTS.md` 判定、不会重复注入；`attachment: instructions` 带 `path`/`type` 可用于核对加载结果；hooks 事件表 32 个仍在。版本差异按 `claude-code/prompt-design.md` 的未复核项处理。仓库根 `AGENTS.md` 会被注入，可能与项目 `CLAUDE.md` 叠加；改动指令布局时按 [`claude-code/prompt-design.md`](claude-code/prompt-design.md) §3 复核。
- Claude Code 加载机制与 ZCode 不同：cwd 到根**全链拼接**、子目录懒加载、`CLAUDE.local.md`、`~/.claude/rules/`（含 `paths:`）、auto memory 每仓库目录——放置规则见包 `README.md`，不要照搬 zcode 的"最近一个"结论。
- 机器事实与技能路由放本机 `machine-profile.md` / `skill-routing.md`，不进包；`~/.claude/skill-routing.md` 与 `~/.zcode/skill-routing.md` 按宿主各自维护。
- 改动本包后跑 `bash claude-code/global-instruction/validate.sh`；安装目录下再跑 `bash ~/.claude/global-instruction/validate.sh` 校验 live 同步。
- 公开可见；**不得放入密钥、token 或凭据**；不要把 live `settings.json`（含真实 token）复制进包或模板。

## Codex 提示词体系文档

[`codex/prompt-design.md`](codex/prompt-design.md) 记录 Codex 0.167.1 完整源码基线及 0.180.0 指令发现/运行态复核：模型目录提供的 base instructions、WorldState 增量上下文、`AGENTS.md` root→cwd 指令链、Skill、MCP、Hooks、Plugins、Subagents、Memories、Compaction 与 Prompt Caching，并给出本机快照、harness 映射、常量与复现命令。文档区分已确认/推断/未知；版本相关、机器相关，不属于可移植包。

## 自定义接入与高权限 Shell

[`codex/custom-provider-and-privileged-shell.md`](codex/custom-provider-and-privileged-shell.md) 记录 Codex 的非官方 API 接入：`[model_providers.*]`、`base_url`/`env_key`/`wire_api`、`model_catalog_json` 目录字段、模型列表的查法、验证与故障排查，以及 `codexx`（`--dangerously-bypass-approvals-and-sandbox`）别名能做什么、不能保证什么。示例一律用占位符，不含 token；版本相关，不属于可移植包。

[`claude-code/custom-provider-and-privileged-shell.md`](claude-code/custom-provider-and-privileged-shell.md) 记录 Claude Code 2.1.333 的 Anthropic 兼容网关接入：`ANTHROPIC_BASE_URL`/`ANTHROPIC_AUTH_TOKEN`、模型别名映射、上下文/推理/超时变量、实测的环境变量优先级，以及 `claudex`（`--dangerously-skip-permissions`）的边界（root/sudo 会被拒绝、`--restricted` 会拒绝 bypass）。示例一律用占位符，不含 token。

两篇文档都记录了会话历史（Codex rollout / Claude JSONL）可能落明文凭据的风险、检测脚本与轮换/清理顺序。

## Codex 全局指令与模板

`codex/global-instruction/` 是**可移植**的 Codex 全局策略包，与 zcode/claude-code 包同源异构（共享 §0-§11 行为策略，含诚实/事实/证据链、任务合同、自主级别与 playbook 路由；发现规则、记忆与配置模板按 Codex 机制适配）。不是技能，不随技能安装：

- `AGENTS.md` —— 跨项目行为约束（优先级 / MUST 底线 / 工作流 / 完成定义 GATE / 调试熔断 / 沟通 / 能力路由 / Codex 指令发现 / 机器环境 / 工作流默认值）。
- `SEDS.md` —— 项目级 `AGENTS.md` 十四段式模板（序言为 Codex 发现规则：全局 + root→cwd 拼接 / 同目录 override / 32 KiB 预算 / 不读 CLAUDE.md / 不懒加载）。
- `README.md` —— 安装（最小/完整）/放置矩阵/新会话自检/卸载/维护/安全。
- `validate.sh` —— 包自检：JSON/TOML/shell/链接/密钥 + 预算（≤240 行/20,000B）+ 无 `@` import + 无跨宿主引用 + 门禁回归。
- `templates/` —— machine-profile、Memories、MCP TOML、hooks JSON、plugins TOML、skill-routing、精选技能安装脚本、`quality.just`、体检脚本。
- `guides/` —— 同源 8 篇 + `codex-harness-inspection.md`，另含六个按需任务 playbook（`investigate`/`fix`/`build`/`refactor-perf`/`review-ship`/`long-run`）以及 `agent-brief.md`、`decision-log.md`、`verification.md`。
- `archive/` —— 建立本包前的状态说明，**非可移植**。

维护规则：

- **live 文件由包安装**：`~/.codex/AGENTS.md` 是包内 `AGENTS.md` 的副本；`~/.codex/global-instruction/` 保存完整包，`SEDS.md`/`guides`/`templates`/`validate.sh` 用软链。改全局策略先改包，再同步 live 副本。
- **本机事实分离**：`~/.codex/machine-profile.md` 与 `~/.codex/skill-routing.md` 是本机文件，**不进仓库**；不要把主机、端口、token 写进 `AGENTS.md`。
- **Codex 发现机制与 ZCode/Claude Code 不同**：全局 `AGENTS.override.md` → `AGENTS.md`；项目根→cwd 逐目录拼接；同目录 override 替换；项目链默认 32 KiB；提示词发现不读 `CLAUDE.md`、不支持 `@import`、子目录不懒加载。
- 改动本包后跑 `bash codex/global-instruction/validate.sh`，再跑 11 个代表任务：全局规则、项目链/override、拒绝越权、完成门禁并报告证据、只读问题不改代码、非平凡任务先给 Goal/Done/Evidence/Boundary、破坏操作先确认并回显目标、Skill 触发、Hook 门禁、MCP 路由、压缩后重定位。
- 公开可见；**不得放入密钥、token 或凭据**；不要把 live `config.toml`（可能含 provider 凭据配置）或 `machine-profile.md` 复制进包。

## 添加一个新技能

1. **建目录**：`skills/<skill-name>/`，名字用 kebab-case，与 `SKILL.md` 的 `name` 一致。
2. **写 frontmatter**：

   ```yaml
   ---
   name: skill-name
   description: 触发场景 + 能力概述，一句话，≤120 字符为佳
   ---
   ```

   `description` 是 Agent 决定是否加载的唯一依据。**写清楚「什么时候用」，不只是「能做什么」。**

3. **按需建子目录**：
   - `references/` —— 长文档、API 契约、字段表。SKILL.md 里用相对路径引用。
   - `scripts/` —— 可执行辅助脚本。**必须加执行位**（`chmod +x`）。
4. **更新 `README.md`** 的分类索引与技能总数；若是第三方技能，同时更新 `third-party/SOURCES.md` 与许可文件。
5. **自检**（见下）。

## 硬性约定

### 1. 禁止写死环境参数

| 禁止 | 替代 |
|---|---|
| `/opt/1panel` | `<install_dir>`，由探测脚本给出 |
| `192.0.2.10` | `<host>` / 探测结果 |
| `example.com` 之外的真实域名 | 一律用 `example.com` / `example.test` |
| 具体端口（除非是协议固定的） | 从探测结果或 API 查询取 |
| 真实 API Key、密码、token | 绝不出现；只写文件路径与权限要求 |
| 真实账号、邮箱、主机名 | `<user>`、`<owner>@<email-domain>`、`<host>` |

示例 IP 用文档专用网段（`192.0.2.0/24`、`198.51.100.0/24`），示例域名用 `example.com`。

**检查方法（仅自有技能，第三方技能不适用；允许 `127.0.0.1`/`::1` 回环地址）**：

```bash
grep -rnE '([0-9]{1,3}\.){3}[0-9]{1,3}|[a-z0-9-]+\.(com|top|cn|net|org)' \
  skills/1panel-ops/ skills/article-to-blog-publisher/ skills/tauri-thin-client/ 2>/dev/null \
  | grep -vE 'example\.(com|test)|127\.0\.0\.1'
```

### 2. 优先 API，不改生成物

若目标系统有 API：

- 所有状态变更走 API
- 文档里明确标注「这些文件是生成物，不要手改」
- 若某功能确实没有 API，明确写出「只能改配置文件」，并说明为什么

### 3. 能力边界要写清

每个技能必须说明：

- ✅ API 支持什么（已实测）
- ❌ API 不支持什么（需人工介入的）
- ⚠️ 有前提条件的（需要特定权限、特定版本）

### 4. 危险操作要护栏

删除、停机、覆盖、改绑类操作，SKILL.md 里必须写：

> 执行前先向用户确认，并回显目标（id + 名称）

### 5. 脚本规范

- Python 3.8+，仅用标准库（降低依赖门槛）
- 每个脚本有 `--help` 或文档字符串说明用法
- 可执行脚本加执行位
- **只读探测与写操作分开**（如 `p1detect.py` 只读，`p1api.py` 可写）
- 凭据文件权限 `0600`
- 错误信息要可操作：「run scripts/p1detect.py --write」而非「config missing」

### 6. 文档里的环境信息

本仓库要能搬到别的机器，会提交的文档只保留**换机器、换版本后仍然成立**的内容。动笔前先分三类：

| 内容 | 放哪里 | 例子 |
|---|---|---|
| 机制、规则、方法、可移植命令 | 仓库正文；用占位符或版本条件表述 | `~/.claude/projects/<project-slug>/`、「2.1.333 实测」 |
| 机器值：真实路径、账号、端口、主机名、邮箱、网关/模型映射、本机清单 | 每台机器自己的 `machine-profile.md`，或仓库根 `local/`（已 gitignore） | 路由组名、网关端口 |
| 原始机器快照（追溯用） | `*/global-instruction/archive/`，入库前脱敏 | 改写前的全局指令 |

- **带日期的本机过程叙述**（升级失败、网络不可达、下载速度、"本机已于某日创建…"）不进可移植面：三个包的 `README.md`/`guides`/`templates`、根 `AGENTS.md`/`README.md`、`third-party/`。确需记录时压成「复核日期 + 版本 + 结论」，放进对应宿主的机器相关文档。
- `*/prompt-design.md` 与 `*/custom-provider-and-privileged-shell.md` 是版本/机器相关文档，允许带版本与日期的观测数值，但同样不得出现真实路径、账号、端口、模型名；复现命令里的路径与 slug 要现算或用占位符。
- 机器值不是机密时也一样外移：它在别的机器上不成立，而且当天就会过期（同一个表里混进两个日期的观测后自相矛盾）。

## 自检（可执行门禁，不是清单散文）

机械项已钉进 `scripts/repo-check.sh`（一次跑完：自有技能语法/执行位/本机标识、
frontmatter `name`==目录、README 计数与完整索引一致性、冲突标记、构建产物、已跟踪文件
机器标识、三包 `validate.sh`、跨包一致性、shared/ 渲染同步）。

```bash
bash scripts/repo-check.sh           # 提交前跑；10 项全 PASS 才算过
git config core.hooksPath .githooks  # 每个 clone 一次：让 pre-commit 自动执行上面的命令
```

pre-commit 钩子即本仓库自己的「重复纠错→结构化」落地：此前 10 步清单靠自觉，连续两次
收录技能时漏更索引；现在漏了提交不进去（紧急跳过 `SKIP_REPO_CHECK=1`，跳过须在汇报中说明）。

仍靠判断、无法机检的项（提交前人工过一遍）：

- **第三方同步**：`git pull` 上游后逐文件对账，更新 `third-party/SOURCES.md` 的 commit（门禁只保证清单存在，不校验内容新鲜度）。
- **能力边界描述**：新增/改技能时人工核对 SKILL.md 的 ✅/❌/⚠️ 与实测一致（硬性约定 3）。
- **危险操作护栏**：删除/停机/覆盖类步骤在 SKILL.md 里有「先确认并回显目标」字样（硬性约定 4）。
- **文档语言与仓库惯例**：中英双份的 README/AGENTS 计数、索引同步由门禁查语义，措辞仍需人审。

## 提交约定

- 提交信息用中文或英文均可，说明「改了什么、为什么」
- 一个提交只做一件事
- **不提交**：`__pycache__`、`*.pyc`、凭据文件、环境探测生成的 `profile.json`
- 不加 AI 署名尾注

## 版本与兼容

- 技能内部的破坏性变更（改脚本参数、改 SKILL.md 结构）在提交信息里标注 `BREAKING`
- `SKILL.md` 的 frontmatter `name` 一旦发布**不要改名**——使用者可能已装到本地目录

## English summary

Repository conventions for agents and contributors:

- Root is a **container**, not a skill. Each `skills/<name>/` is independently distributable.
- `zcode/global-instruction/` is a **portable** ZCode global-policy package sharing the §0-§11 policy skeleton with the Claude Code and Codex packages (honesty/facts/evidence-chain, task contract, autonomy levels, playbook routing): `AGENTS.md`, `SEDS.md`, `templates/` (machine profile, memory, MCP/hooks, quality gate, health check), `guides/` (shared 8 guides plus six on-demand task playbooks and agent-brief/decision-log/verification), `validate.sh` (package self-check, budget checks and quality-gate regression), and `archive/` (sanitized machine-specific ai-memory/jcode snapshots, not portable). The live `~/.zcode/AGENTS.md` is the machine adaptation (package `AGENTS.md` + a local `## 12.` section) and must not be overwritten by the repo copy; rebuild it with the package README's live-rebuild recipe, and `validate.sh` run from the installed copy checks that live sync. Machine facts belong in a per-machine `machine-profile.md`, not in the repo policy.
- `zcode/prompt-design.md` documents the ZCode prompt architecture: built-in prompts, instruction-file discovery, native/ai-memory, skills, MCP, hooks, plugins, subagents and compaction, with evidence levels and reproduction commands.
- `claude-code/global-instruction/` is a **portable** Claude Code global-policy package sharing the §0-§11 policy skeleton with the ZCode and Codex packages (honesty/facts/evidence-chain, task contract, autonomy levels, playbook routing), with discovery rules, auto memory and config templates adapted to Claude Code mechanics. It ships `CLAUDE.md`, six on-demand task playbooks, agent-brief/decision-log/verification guides, and a validator that also checks live §0-§11 sync from an installed copy. The live `~/.claude/CLAUDE.md` is the machine adaptation (package §0-§11 + local §12) and must not be overwritten by the repo copy. The canonical install is the package directory `~/.claude/global-instruction/` (policy references resolve there; no symlinks required, which matters on Windows where MSYS `ln -sfn` silently degrades to a copy). Claude Code concatenates every ancestor `CLAUDE.md` (not nearest-only), lazy-loads subdirectory files, and reads `CLAUDE.local.md`; verified at runtime on 2.1.357 (Orca Windows) that the user-level `CLAUDE.md` is not double-loaded as a project file and that `AGENTS.md` loads only when no `CLAUDE.md` exists on the ancestor chain. Run `bash claude-code/global-instruction/validate.sh` after changes.
- `codex/global-instruction/` is a **portable** Codex global-policy package sharing the §0-§11 policy skeleton with the ZCode and Claude Code packages (honesty/facts/evidence-chain, task contract, autonomy levels, playbook routing), adapted to Codex mechanics: `AGENTS.override.md`/`AGENTS.md` global precedence, root→cwd project chain, per-directory overrides, a 32 KiB project budget, no `CLAUDE.md` prompt discovery, no `@import`, and no subdirectory lazy loading. It ships six on-demand task playbooks plus agent-brief/decision-log/verification and `codex-harness-inspection` guides. The live `~/.codex/AGENTS.md` is a copy of the package policy; machine facts live in `~/.codex/machine-profile.md` and `~/.codex/skill-routing.md`. Run `bash codex/global-instruction/validate.sh` after changes.
- `codex/prompt-design.md` documents the Codex 0.167.1 full-source baseline and the 0.180.0 instruction-discovery/runtime recheck: model-owned base instructions, incremental WorldState context, AGENTS.md discovery, skills, MCP, hooks, plugins, subagents, memories, compaction and prompt caching, with evidence levels and reproduction commands.
- `skills/` currently holds 3 first-party skills (`1panel-ops`, `article-to-blog-publisher`, `tauri-thin-client`), 127 licensed vendored third-party skills, and 19 skills with unconfirmed provenance/license (included at the owner's explicit request; see `third-party/UNVERIFIED.md`). Keep vendored content as upstream wrote it; provenance/versions/licenses live in `third-party/SOURCES.md` and `third-party/licenses/`. Upstream capabilities that are useful for coding agents but not vendored as skills (toolchain-bound MCP/CLI projects) are recorded in `third-party/EXTERNAL-CAPABILITIES.md`. Never add a skill whose license or upstream is unclear without the owner's explicit approval.
- **Never hardcode** machine-specific values (IPs, domains, ports, install paths) in **first-party** skills. Use placeholders resolved by detection scripts.
- **Keep machine values out of committed docs.** Mechanism, rules and portable commands stay in the repo with placeholders (`<port>`, `<project-slug>`) or version conditions. Real paths, accounts, ports, hostnames, emails, gateway/model mappings and local inventories go to the per-machine `machine-profile.md` or the gitignored `local/`. Dated "on this machine I…" narratives do not go into portable surfaces (package README/guides/templates, root `AGENTS.md`/`README.md`, `third-party/`). Snapshots in `archive/` must be sanitized before commit.
- **Prefer APIs over generated files.** Document which files are generated and must not be hand-edited.
- Mark capability boundaries: what the API supports, what needs human action.
- Destructive operations require explicit user confirmation in the skill docs.
- Scripts: stdlib-only Python 3.8+, executable bit set, read-only detection separate from write operations, credentials at `0600`.
- Run `bash scripts/repo-check.sh` before committing (or enable the versioned pre-commit hook once per clone: `git config core.hooksPath .githooks`); it mechanically covers syntax, exec bits, env identifiers, frontmatter, README counts/index, conflict markers, build artifacts, tracked machine identifiers, all three package validators, cross-package consistency and shared/ render sync. Judgment-based items are listed in the「自检」section. Never commit `__pycache__` or credentials.
- The three packages' §0-§8 policy is rendered from `shared/global-instruction/` (single source: `strategy.md` + per-host `hosts/<pkg>.md`); the in-package policy files are generated — edit the shared source and re-render with `python3 shared/global-instruction/render.py --write`.
