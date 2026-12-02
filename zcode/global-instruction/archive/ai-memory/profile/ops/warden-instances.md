---
kind: rule
abstract: 进程守护分实例：主例存量不动；路径例 <proc-guard>-<后缀> 配置 <路径>/<proc-guard>/、独立 token、端口按路径 AGENTS.md。
entities:
- proc-guard
- systemd
- port-allocation
tags:
- proc-guard
- ops
- machine
tier: procedural
type: Note
generated:
  by: process:ai-memory/3.4.2
  at: 2026-11-09T09:11:16Z
---
# 进程守护：按工作路径分实例（本机方案）

- **方案**：主实例 `<proc-guard>.service`（systemd --user，只绑 `127.0.0.1`，配置 `~/.config/<proc-guard>/services.toml`）托管账户级基础设施与若干存量服务，**存量不迁移**；各工作路径的编译产物/联调服务用独立实例 `<proc-guard>-<后缀>`，API 端口从约定基址起顺排（分配前 `ss -ltn` 查重；已被业务进程占用的端口勿复用）。
- **专属实例布局**：配置 `<路径>/<proc-guard>/config/services.toml`（data/、logs/ 同目录锚点落盘；服务注册用绝对路径，相对锚点=`<proc-guard>/` 目录）；二进制统一复用主实例那份保版本一致（测试新构建才临时指新路径）；每实例独立 `auth_token`（`openssl rand -hex 24`，配置 chmod 600，只绑 127.0.0.1）；systemd user 单元 enable（Linger=yes 时跨会话常驻）。
- **业务端口**：各路径在自己名下划定连续空闲大块，记录于该路径 AGENTS.md「端口分配」节（例：某工作路径 = 20000–20099，其中一个服务用 20000/20001/20002）。被托管程序的配置也放路径 `<proc-guard>/config/` 做覆盖，不改仓库自身默认配置。
- **操作纪律**（手册见该项目 `docs/AGENT-GUIDE.md` §8）：start 非幂等（运行中 409 → 用 restart）；daemon 运行时勿手编 services.toml（走 API 写回，或先 stop 单元再改）；配置加载失败退出码仍为 0（判输出文本不判码）；401 body 是纯文本。
- **已部署示例**：某工作路径 → `<proc-guard>-<实例>.service` @ `127.0.0.1:<port>`，操作指南放该路径的 `docs/` 下。