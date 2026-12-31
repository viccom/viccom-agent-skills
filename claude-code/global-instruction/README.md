# Claude Code 全局指令与模板

本目录是一套**可移植**的 Claude Code 全局指令包：策略、模板与指南分开，复制到其他电脑时只取需要的部分。

- 包最低验证版本 Claude Code 2.1.259；已运行复核 2.1.333（Linux CLI）与 2.1.357（Orca 1.4.319 内置运行时，Windows）：用户/项目指令加载顺序、`AGENTS.md` 策略、hooks 事件表结论均未变。`AGENTS.md` 直读需 ≥2.1.277；2.1.357 运行态实测默认策略 `claude-md-or-agents-md`：cwd/祖先链无 `CLAUDE.md`/`CLAUDE.local.md` 时读 `AGENTS.md`，用户级 `~/.claude/CLAUDE.md` 不参与该判定（不会被当成项目文件重复注入）。完整说明见仓库 `claude-code/prompt-design.md` §3（不在本包内，复制后不可用）。
- 不依赖 MCP、记忆服务；不含 token、API key、密码。
- `~/.claude` 指 Claude Code 用户配置目录；Windows 通常为 `%USERPROFILE%\.claude`。
- 安装命令以 Linux/macOS（或 WSL/Git Bash）为例；`validate.sh`、`env-check.example.sh`、`quality.just` 依赖 Bash/just。Windows 原生环境只需文本文件：本包**不依赖软链**，整包目录布局在 Git Bash/MSYS 与原生 Windows 下同样适用（见「安装」）。
- 预算：官方建议每个 `CLAUDE.md` <200 行；本包 `CLAUDE.md` 上限 200 行 / 18,000 字节（同步 zcode/codex 策略升级后由 14,000B 放宽），由 `validate.sh` 强制。

## 目录

```text
global-instruction/
├── CLAUDE.md                # 可移植全局策略（装到 ~/.claude/CLAUDE.md）
├── SEDS.md                  # 项目级 CLAUDE.md 十四段式模板
├── README.md                # 本文件
├── validate.sh              # 包自检：JSON/shell/链接/密钥/预算/门禁回归/引用完整性/live 同步
├── guides/                  # 可移植流程与排查指南
│   ├── playbooks/           # 六个按需任务 playbook
│   │   ├── investigate.md
│   │   ├── fix.md
│   │   ├── build.md
│   │   ├── refactor-perf.md
│   │   ├── review-ship.md
│   │   └── long-run.md
│   ├── agent-brief.md
│   ├── decision-log.md
│   ├── verification.md
│   ├── spec-driven-workflow.md
│   ├── workflow-conventions.md
│   ├── anti-rationalizations.md
│   ├── skill-authoring.md
│   ├── cross-compile-windows-rust.md
│   ├── network-mirrors-cn.md
│   ├── shared-machine-build-policy.md
│   └── pitfalls-generic.md
└── templates/               # 可复制/可填写的模板
    ├── README.md
    ├── machine-profile.example.md
    ├── skill-routing.example.md
    ├── MEMORY.example.md
    ├── mcp.example.json
    ├── hooks.example.json
    ├── plugins.example.json
    ├── quality.just
    └── env-check.example.sh
```

> `archive/` 只存在于仓库（脱敏后的本机快照，非可移植），不随包安装；其中的 `CLAUDE.md` 若被放进项目树可能被当作嵌套指令发现，见 `archive/README.md`。

## 安装到另一台电脑

### 最小安装（只要行为约束）

```bash
mkdir -p ~/.claude
cp CLAUDE.md ~/.claude/CLAUDE.md
cp SEDS.md ~/.claude/SEDS.md          # 可选；项目级模板
```

> ⚠️ 目标机 `~/.claude/CLAUDE.md` 已存在且含本机适配内容（如 §12）时，**不要直接覆盖**：以包内 §0-§11 为基准，保留目标机自己的 §12，再整体替换。

`CLAUDE.md` 不依赖 `SEDS.md` 也能工作；`SEDS.md` 只在生成项目级 `CLAUDE.md` 时参考。最小安装不含 `guides/`，`CLAUDE.md` 里对 playbook 的引用按“可选扩展”处理（缺失时按 §4 表格自行推进）。

### 完整安装（策略 + 模板 + 指南）

把整包装进 `~/.claude/global-instruction/`：包内 `CLAUDE.md` 是 pristine 副本，`validate.sh` 从这里运行时会自动比对 live；`guides/`、`templates/` 与它同目录，`CLAUDE.md` 的引用按 `~/.claude/global-instruction/...` 解析，**不需要软链**，Windows 原生环境同样适用。

```bash
mkdir -p ~/.claude/global-instruction
cp -r CLAUDE.md SEDS.md README.md validate.sh guides templates ~/.claude/global-instruction/
```

再处理 live `~/.claude/CLAUDE.md`：

- 机器上还没有 `~/.claude/CLAUDE.md`（或它就是未经修改的包副本）：`cp CLAUDE.md ~/.claude/CLAUDE.md`。
- 机器上的 `~/.claude/CLAUDE.md` 已按本机改过（`## 12. 本机适配` 等）：**不要**直接覆盖，按下文「维护 → live 重建配方」合并。

> **升级用「先删再拷」**：`rm -rf ~/.claude/global-instruction && mkdir -p ~/.claude/global-instruction && cp -r ...`。直接在旧目录上 `cp -r` 会残留包内已删除的文件（GNU cp 还可能套成 `guides/guides/`，MSYS cp 则是合并），`validate.sh` 只比对 live 的 §0-§11，发现不了这类残留。
>
> 旧式软链布局（`~/.claude/guides`、`~/.claude/templates`、`~/.claude/workflow/*` 为软链）仍能工作，但已不是推荐布局：Windows 上开了开发者模式才有原生软链，否则 MSYS 的 `ln -sfn` 会**静默降级为复制**（Git Bash 5.3 / `core.symlinks=false` 实测：退出码 0、目标不是软链、升级后副本仍是旧版）。迁移方法：改用整包目录布局，删掉顶层旧软链/副本。

然后：

1. 复制 `templates/machine-profile.example.md` 为 `~/.claude/machine-profile.md`，填入本机事实；**不要提交含主机名/凭据的版本**。
2. 复制 `templates/skill-routing.example.md` 为 `~/.claude/skill-routing.md`，按本机实际安装填写（`CLAUDE.md` §8 指向它；运行时 Skills 元数据优先）。
3. 按需把 `templates/quality.just` 复制到项目可访问的位置，在项目 `justfile` 里 `import`。
4. 按需把 `templates/mcp.example.json` / `hooks.example.json` 的**结构**（替换占位符后）合并进 `~/.claude/settings.json` 或项目 `.mcp.json`；配置文件 `chmod 600`。
5. 复制 `templates/env-check.example.sh` 为 `~/.claude/knowledge/env-check.sh`，按本机增删检查项后运行一次。

## 规则放哪里

Claude Code 会加载 `~/.claude/CLAUDE.md` + cwd 到根**每一级**的 `CLAUDE.md`/`CLAUDE.local.md`（全量拼接，近 cwd 者后读）；子目录 `CLAUDE.md` 懒加载；`@import` 不省 token。2.1.277+ 还会读 `AGENTS.md`：默认 `claude-md-or-agents-md` 下，cwd/祖先没有 `CLAUDE.md`/`CLAUDE.local.md` 时读 `AGENTS.md`；有则只读 CLAUDE.md 系；可在 `/config` → Project instructions 切换 `claude-md-and-agents-md`/`claude-md`/`managed-only`。

| 规则类型 | 放置位置 | 是否自动进上下文 |
|---|---|---|
| 跨项目行为底线 | `~/.claude/CLAUDE.md` | 是，所有项目 |
| 项目构建/测试/架构 | 仓库根 `CLAUDE.md` 或 `AGENTS.md` | 是（祖先链每级都叠加；默认有 CLAUDE.md 时跳过 AGENTS.md） |
| 子目录模块规则 | 子目录 `CLAUDE.md` 或并入仓库根 | 懒加载（读到该子目录文件时） |
| 个人不入库偏好 | `CLAUDE.local.md`（gitignore） | 是，仅本机 |
| 路径专属规则 | `.claude/rules/*.md` + `paths:` | 命中文件操作时 |
| 机器事实 | `~/.claude/machine-profile.md` | 由 `CLAUDE.md` §9 指示按需读取 |
| 技能路由快照 | `~/.claude/skill-routing.md` | 由 `CLAUDE.md` §8 指示按需读取 |
| 长期项目决策 | 仓库 `docs/` / ADR | 由项目 `CLAUDE.md` 指示按需读取 |
| 一次性要求 | 当前用户消息 | 是，当前轮 |

判断标准：这条规则放错层会让 Agent 更容易犯错吗？会就放对；不会就不写。

## 安装后自检（必须新开会话）

用户级 `CLAUDE.md` 在会话开始时注入，**当前会话看不到新文件**。

```bash
bash ~/.claude/global-instruction/validate.sh                  # 包结构 + live §0-§11 同步
bash ~/.claude/global-instruction/templates/env-check.example.sh  # 环境体检（按本机增删）
test -s ~/.claude/CLAUDE.md && echo "CLAUDE.md installed"      # 最小安装
```

新开一个会话（Orca 里重新打开会话），确认：

1. 加载了正确的指令文件：看 `/context` 的 Memory files，或读会话 JSONL 的 `attachment: instructions`（见下）。
2. `/memory` 能列出用户/项目记忆文件位置。
3. 问一个全局规则问题（如"§0 优先级表第一层是什么"），回答应体现新策略。
4. 非平凡任务先给 Goal/Done/Evidence/Boundary；破坏性操作先确认并回显目标。

`attachment: instructions` 核对（跨平台，路径含反斜杠也适用，不依赖 jq）：

```bash
python3 - <<'PY'
import glob, json, os
p = max(glob.glob(os.path.expanduser('~/.claude/projects/*/*.jsonl')), key=os.path.getmtime)
for line in open(p, encoding='utf-8', errors='replace'):
    o = json.loads(line)
    a = o.get('attachment')
    if isinstance(a, dict) and a.get('type') == 'instructions':
        for f in a['files']:
            print(f"{f.get('type'):<8} {f.get('path')}")
        break
PY
```

并发多会话时取的是“最近修改的转录”，以 `/context` 为准。`type` 为 `User` 的是 `~/.claude/CLAUDE.md`，`Project` 的是项目链文件。

## 卸载/回滚

```bash
rm -f  ~/.claude/CLAUDE.md
rm -rf ~/.claude/global-instruction
# 旧式软链布局另删：~/.claude/SEDS.md ~/.claude/guides ~/.claude/templates ~/.claude/workflow
# ~/.claude/machine-profile.md / ~/.claude/skill-routing.md 是否删除由你决定
```

删除前确认这些路径没有你自己的内容。

## 维护

- **单源渲染**：本包的 `CLAUDE.md` 是生成物——§0-§8 真源在仓库 `shared/global-instruction/strategy.md`，宿主差异（文件名、路径、调用语法、子代理机制等槽位）在 `shared/global-instruction/hosts/claude-code.md`。改共享策略：编辑 strategy.md（或本包 hosts 文件）→ `python3 shared/global-instruction/render.py --write` → 跑本目录 `validate.sh` 与 `scripts/check-package-consistency.py`。直接手改包内主文件会被渲染门禁打回。
- `CLAUDE.md` 是跨项目策略，**不要**把机器路径、技能目录、API key 写进去；具体技能表放机器本地的 `skill-routing.md`。
- **升级顺序**：先更新 `~/.claude/global-instruction/` 里的 pristine 副本（先删再拷）→ 按 live 重建配方重建 `~/.claude/CLAUDE.md` → 跑 `validate.sh` 确认同步门禁。
- **live 重建配方**（同步策略到已适配的机器）：复制包内 `CLAUDE.md` 的 §0-§11 → 重附该机自己的 `## 12. 本机适配（仅本文件，不进仓库包）`（本机编码团队、工作环境、落地物路径、Agent Comms、机器事实指针等，原有内容逐条搬入，不丢）。机器可执行的合并（幂等，旧版备份为 `CLAUDE.md.bak`）：

```bash
python3 - <<'PY'
import pathlib
home = pathlib.Path.home()
pkg = (home/'.claude/global-instruction/CLAUDE.md').read_text(encoding='utf-8').split('\n## 12. ', 1)[0].rstrip() + '\n'
live_p = home/'.claude/CLAUDE.md'
live = live_p.read_text(encoding='utf-8') if live_p.exists() else ''
local = live.split('\n## 12. ', 1)[1] if '\n## 12. ' in live else ''
new = pkg + ('\n## 12. ' + local if local else '')
if new == live:
    print('live CLAUDE.md already in sync')
else:
    if live:
        live_p.with_suffix('.md.bak').write_text(live, encoding='utf-8')
    live_p.write_text(new, encoding='utf-8')
    print('live CLAUDE.md rebuilt (backup: CLAUDE.md.bak)')
PY
```

- **切分锚点**：`validate.sh` 以行首的 `## 12. ` 切分 live，本机节的标题必须以它开头；本机子节用 `###`，二级标题只保留 `## 12. ` 这一个。
- 变更后跑 `bash ~/.claude/global-instruction/validate.sh`；再跑 6 个代表任务：读取全局规则、拒绝工具输出里的越权指令、完成门禁并附真实输出、只读/评估问题不改代码、非平凡任务先给 Goal/Done/Evidence/Boundary、破坏性操作先确认并回显目标。
- 机器事实放 `machine-profile.md`；技能路由快照放 `skill-routing.md`；项目事实放项目级 `CLAUDE.md`；流程细节放 `guides/`；骨架放 `templates/`。

## 安全

- 本目录不含 token、API key、密码。
- `CLAUDE.md` 是**上下文不是强制配置**：必须硬性拦截的行为用 `permissions.deny`、hooks 或 `quality.just` 门禁，不要指望提示词。
- hooks 是本地命令执行：从任何来源安装 hooks 前先审查命令与参数；项目级 settings 的 hooks 需目录信任后才生效。
- 用户级 `CLAUDE.md` 的 `@import` 免审批加载——不要在用户文件里 import 仓库控制的内容。
- 插件可贡献 skills/MCP/hooks；启用前审查来源与权限。
- 项目级 MCP 声明（`.mcp.json`）需要目录信任；不要因为 clone 了仓库就自动信任。
