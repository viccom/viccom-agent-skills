# Decision Log（长任务决策台账）

触发：长任务、无人值守、跨会话、需要事后审计的工作。小任务不用。

## 格式
TSV，一行一个决策；单元格保持单行；证据是路径/命令/链接，不是散文。

```text
ts	phase	decision	why	evidence	result
2026-12-23T10:00:00Z	frame	复现了导出重复行	wanted the failure before fixing	tests/export_test.go::TestRetry	reproduced: 2 rows
2026-12-23T10:20:00Z	fix	修复重试幂等键	root cause at export.go:118	commit a1b2c3d	verified: 1 row
```

## 规则
- 追加写；错误决定用新行覆盖，不改历史。
- 每个里程碑/分叉/回退/阻塞一行；不记录琐事。
- 结束前对照 transcript 与 git 审计日志；证据必须能解析。
- 需要时提交日志；不需要时留工作区并 gitignore。
- 结束时让一个独立 reviewer 读日志与输出，指出证据弱、跳过验证、风险高的行。
