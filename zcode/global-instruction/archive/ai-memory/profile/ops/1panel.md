---
tags:
- 1panel
- ops
- proc-guard
- supervisor
tier: semantic
type: Note
generated:
  by: process:ai-memory/3.4.2
  at: 2026-11-09T04:14:30Z
---
# 本机运维入口：1Panel

网站发布/反代、SSL 证书申请、计划任务一律走 1Panel（skill：`1panel-ops`）；Agent 进程守护用各自的 `<proc-guard>` 实例，1Panel 的 supervisor 仅系统级场景用。

- 不要手改 `/opt/1panel/www/` 下的 openresty 生成物——面板看不到也管不了，走 API 面板会自动 nginx -t + reload。
- 入口脚本：skill 内 `scripts/p1api.py`；凭据文件权限 0600，API 只监听本机回环；基址与端口由 `p1detect.py` 探测给出，不记录在公开仓库。
- 证书走 DNS-01（DNS 服务商账号在面板内配置）；域名解析到内网 IP 时 HTTP-01 不可用。
- Agent 工作路径下的常驻进程由各 Agent 独立的 `<proc-guard>` 实例托管，不要顺手塞进 1Panel 的 supervisord。
- 契约与 13 条实测坑见 skill 内 SKILL.md 与 references/api.md。
