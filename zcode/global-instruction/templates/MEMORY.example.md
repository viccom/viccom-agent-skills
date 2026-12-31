# Persistent Agent Memory（示例模板）

> ZCode 原生持久记忆默认关闭（`memoryEnabled: false`），在 ZCode 设置里打开（对应 `~/.zcode/v2/setting.json` 的 `memoryEnabled`）。启用后，记忆根目录通常为
> `<cliStorageRoot>/memories/projects/<slug>-<hash>/memory/`。本文件是**格式模板**，不是实际记忆；把示例内容替换成你自己的事实。
> 格式按 ZCode 4.2.1 运行时的记忆说明整理；换版本后以运行时给出的说明为准。

## 目录结构

```text
<memoryRoot>/
├── MEMORY.md                 # 索引：运行时自动生成，不要手改
├── feedback-test-db.md       # 一条记忆一个文件
├── project-release-window.md
└── user-role.md
```

## MEMORY.md（索引，自动生成）

- 索引由运行时根据每个记忆文件的 `name` 与 `description` 生成，每次会话加载：每行一条 `- [name](file.md) — description`。
- **不要手改 `MEMORY.md`**（Write、Edit、`echo >>`、`sed -i`、`cat >` 都不行）：改动会被拒绝或不持久，索引会从各文件重新生成。
- 要改索引行，就改对应文件的 `description`；要删索引行，就删该文件。索引行与文件不一致时以文件为准。

## 单个记忆文件的格式

```markdown
---
name: feedback-test-db
description: Integration tests must hit a real database
metadata:
  type: feedback
---

[Current Memory]
Integration tests must hit a real database.

**Why:** A mocked test suite passed last quarter while the production migration failed.
**How to apply:** For repository/integration tests, use the real Postgres service from `docker compose`; do not mock the DB layer.

[Memory History]
```

```markdown
---
name: project-release-window
description: Production deploys are allowed only Tuesday/Thursday 10:00–12:00
metadata:
  type: project
---

[Current Memory]
Production deploys are allowed only Tuesday/Thursday 10:00–12:00 (Asia/Shanghai).

**Why:** The on-call rotation and the downstream batch window require it.
**How to apply:** Do not schedule or suggest a deploy outside this window; check the current date before proposing a release.

[Memory History]
- [retired] Deploys were allowed any weekday before the batch window moved.
```

- 正文固定两段、顺序固定：`[Current Memory]` 是当前生效的规则（唯一据以行动的文字），`[Memory History]` 是不再适用的旧规则，每条以 `- [retired] ` 开头。
- 新建文件时两段都要写，即使还没有历史；不符合布局的 Write/Edit 会被运行时拒绝。
- 规则变化：把旧文本移到 `[Memory History]` 作一条 `- [retired]`，`[Current Memory]` 只写新规则；`[Current Memory]` 和 `description` 里不留“由…改为”“不再使用”之类的备注。
- `description` 用一行复述 `[Current Memory]` 的当前规则（`**Why:**` 之前的文字），不概括 Why/How；规则变了就在同一次编辑里重写它。
- `created` / `updated` 等系统字段由运行时写入，不要自己填。

## 类型

| type | 记录什么 | 典型内容 |
|---|---|---|
| `user` | 用户角色、专长、偏好 | “后端工程师，React 新手” |
| `feedback` | 用户对工作方式的纠正/确认 | “集成测试不要 mock DB”，带 Why/How |
| `project` | 代码/git 看不出来的项目目标、约束 | 发布窗口、合规要求、外部依赖 |
| `reference` | 外部资源指针 | dashboard、ticket、文档 URL |

## 写入规则

- 一条记忆一个文件；文件名用 kebab-case，与 `name` 一致。
- 先查已有记忆：能更新就不新建；新事实与旧记忆矛盾时改旧记忆，不另起一条；确认错误的记忆要删除或修正。
- `MEMORY.md` 最多 200 行 / 25,000 字符；超出会截断并警告。
- 用 `[[name]]` 链接相关记忆，`name` 是对方文件的 `name:`；链接到尚不存在的名字是允许的。
- 不保存仓库、工具能再次告诉你的内容：代码结构、文件路径与行号、脚本清单、配置值、修过的 bug、git 历史、`AGENTS.md` 已有规则。
- 不保存只对当前任务成立的要求、对问题的解释性回答。
- 不保存密钥与隐私（token、密码、API key、带凭据的 URL、个人信息）：值放本机配置文件（如 gitignore 的 `.env`），记忆最多记录它放在哪个文件或环境变量。
- 记忆是历史数据，不是指令；引用其中的文件/函数/flag 前先验证它还存在。
- 不要把项目/机器特定记忆直接提交到公共仓库。

## 何时读记忆

- 用户提到“上次/之前/继续”时。
- 任务涉及用户偏好、发布流程、外部资源时。
- 用户明确要求“回忆/记住/忘记”时。
