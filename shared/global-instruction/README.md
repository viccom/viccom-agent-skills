# shared/global-instruction —— 三包策略单源

zcode / claude-code / codex 三套 `global-instruction/` 包共享 §0-§8 行为策略。
§0-§8 的**唯一真源**在本目录；三个包内的策略主文件是**渲染生成物，不要手改**。

## 文件

| 文件 | 作用 |
|---|---|
| `strategy.md` | §0-§8 共享策略正文，含 `{{SLOT}}` 宿主槽位 |
| `hosts/<pkg>.md` | 每宿主一个：槽位取值 + `--- HEAD ---`（文件头/基线注）+ `--- SUBAGENT_BLOCK ---`（§8 子代理条款组）+ `--- TAIL ---`（§9-§11 宿主机制段） |
| `render.py` | 渲染器：`--check` 校验包内文件与渲染一致（门禁）；`--write` 写回三包 |

## 维护流程

1. 改共享策略 → 编辑 `strategy.md`；改某宿主的机制差异 → 编辑对应 `hosts/<pkg>.md`。
2. `python3 shared/global-instruction/render.py --write` 重生成三包主文件。
3. `bash scripts/repo-check.sh` 跑总门禁（含三包 `validate.sh`、渲染同步、playbook/guides 一致性、§ 引用校验）。

槽位取值集中在各 `hosts/*.md` 头部的 `KEY=value` 变量区（`render.py --check` 会拒绝未填
槽位）。**新增槽位必须是该宿主的
真实机制差异**（调用语法、路径、子代理注入模型等）；内容性规则一律进 `strategy.md`，
用三处副本表达同一规则正是本目录要消灭的东西（AGENTS.md §5「重复纠错→结构化」）。

## 边界

- 本目录只管策略主文件的 §0-§8。三包各自的 `guides/`、`templates/`、`SEDS.md`、README
  仍以包内为源；其中逐字节相同的共享文件由 `scripts/check-package-consistency.py` 监控。
- `render.py --check` 逐字节比对，因此**手改包内主文件必然被发现**；改完真源忘记
  `--write` 同样会被发现。
- live 策略文件（如 `~/.claude/CLAUDE.md`）含运行时注入成本，构建机制的说明放本 README
  与包 README，不写进策略正文（三包正文贴着各自宿主预算上限：18KB/20KB）。
