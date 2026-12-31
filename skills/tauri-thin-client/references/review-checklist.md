# 薄客户端交付前审查清单

每条都对应一个被复现的真实缺陷。交付前逐条过；"未验证"的条目要在汇报里单列。

## 进程与状态

- [ ] **跨进程编排锁**：两个终端同时 `start` 不会复制进程树；`stop` 后无孤儿。
      复现方法：`for i in 1..5; do start & start & wait; pgrep -fc <服务>; done`，计数必须恒定。
- [ ] **state 目录只读时在 spawn 前失败**，且不留下运行中的进程。
- [ ] **state 原子写**（临时文件 + rename）；不存在 `state.json.tmp` 残留。
- [ ] **`terminate` 校验死亡**：SIGKILL 兜底后仍存活要返回 `Err`，不能删 state 报"已停止"。
- [ ] **PID 归属按路径**：`state.program` vs `exe()`/`cmd[0]`；处理 `(deleted)` 与 Windows 大小写。
- [ ] **spawn 后先落 state 再交给回收线程**；落盘失败当场 `kill + wait`。
- [ ] **部分启停语义正确**：`stop B` 不停 A（A 是 B 的依赖）；`start B` 时 A 已在跑则不重启 A。
- [ ] **幂等**：重复 `start` 不换 PID；重复 `stop` 不报错。

## 配置与路径

- [ ] **CLI 优先 CWD、GUI 优先 exe 目录**；向上查找 ≤3 级。
- [ ] **id 校验**：`[A-Za-z0-9_-]{1,48}`——service id 会成为日志文件名，web entry id 可能成为窗口 label。
- [ ] **所有相对路径相对于配置文件所在目录**；整包可任意搬动。
- [ ] **`--config` 后面跟另一个 flag 要报错**，不能把 `--json` 当路径。
- [ ] **`auto_start`/`auto_open` 真的接通了**：grep 前端确认有引用；`auto_open` 在默认入口健康后恰好触发一次。

## Tauri 壳

- [ ] **所有 command 是 `async fn`**；`.await` 之后的同步代码没有文件/进程/网络 IO（整体进 `spawn_blocking`）。
- [ ] **互斥守卫单锁 check-and-set**，不是两次加锁。
- [ ] **关窗语义挂在 `WindowEvent::CloseRequested`**，不是 `ExitRequested`（见 close-behavior.md）。
- [ ] **`app.exit(0)` 与 `ExitRequested` 守卫不冲突**（若挂了后者，判 `code.is_none()`）。
- [ ] **capabilities 列出所有窗口 label**；没有"看起来覆盖了远程页"的死配置（远程窗口需要 `remote.urls`）。
- [ ] **`single_instance` 回退聚焦任一存活窗口**。
- [ ] **`src-tauri/gen/` 在 `.gitignore`**；`target/` 同样。
- [ ] **依赖精确 pin**（tauri / tauri-build / 插件）。
- [ ] **CSP 不是 `null`**（至少 `default-src 'self'`）。
- [ ] **多入口共用一个窗口**（或已与用户确认要多窗口）。

## 日志与健康

- [ ] **`log_tail` 读字节 + `from_utf8_lossy`**：36000 字节中文日志在 32 KiB 边界仍可读。
- [ ] **HTTP 健康检查读到 `\r\n`**，不靠单次 read。
- [ ] **启动失败附最近日志**（"端口被占用"要能在错误里直接看到）。
- [ ] **探活用定向刷新**，不 `System::new_all()`。

## 打包与交付

- [ ] **target 目录用 `cargo metadata` 解析**；拷贝后逐文件比 sha256。
- [ ] **README 写清「同一时刻只用一种启动方式」**。
- [ ] **Windows 真机 UIA 断言集跑过**：渲染元素数、`IsHungAppWindow` 恒 false、冷启动端到端、
      重复点击守卫、关窗停服务、多入口单窗口。交叉编译通过**不算**验收。
- [ ] 汇报里"未验证"的条目单独列出，不与已验证混写。
