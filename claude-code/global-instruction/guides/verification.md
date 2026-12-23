# Verification（真实验证）

## 先写 Done 谓词
“完成”= 项目门禁 + 本次任务的 `Done` 谓词满足。谓词必须能 pass/fail。

## 证据按改动类型
| 改动 | 最低证据 |
|---|---|
| CLI | 真实命令 + exit code + 输出 |
| API | 请求/响应 + 状态码 |
| UI | 驱动真实流程 + 截图/视频 |
| DB/迁移 | 写后读回 + 回放/迁移检查 |
| 重构 | 行为 pin / 等价对比 |
| 性能 | before/after trace + limiter + 多次运行 |

## 项目 verify harness
- 优先使用项目已有的 `verify-*` skill 或 `scripts/verify`。
- 没有且需要反复验证 UI/CLI/服务行为时，先建最小 harness：
  - Launch：从空数据启动的精确命令与 ready 条件。
  - Doctor：只读检查实例是否值得驱动。
  - Drive：真实用户路径，稳定选择器/命令。
  - Evidence：截图/视频/日志/DB 读数；清理后仍保留。
  - Cleanup：只杀自己启动的进程。
- 生成后先自己跑一遍；没跑过的 harness 只是草稿。

## 诚实边界
- 编译/单测/CI 绿不等于行为正确。
- 失败、跳过、未覆盖、不可达必须写明。
- 高风险改动：独立 reviewer；finding 必须可复现。
