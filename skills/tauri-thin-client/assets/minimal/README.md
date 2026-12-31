# minimal —— Tauri 2 薄客户端最小可运行示例

在 UERP-rs 交付版（apps/uerp-desktop）基础上**剥到骨架**，并吸收 simulator-v2
desktop-console（2026-12）的审查修复。release 交叉编译实测通过
（`cargo xwin build --release --target x86_64-pc-windows-msvc`，tauri 2.13.1 / Windows）。

- `src-tauri/src/lib.rs`：detect/task_state/start/stop/status/open 六命令（全 async）、
  落文件+超时的子进程封装、互斥任务、ready 提前解禁、单实例（带回退聚焦）+ 窗口状态、
  **关窗语义**（`CloseRequested` 拦截，见下）
- `src-tauri/dist/index.html`：状态条 + 四按钮 + 「已 Ns」进度 + 内部滚动面板

## 接自家编排器

把 `myctl.exe` / `PORT` / 子命令名（start/index/stop/status）替换掉即可。
图标目录借用真实工程产物；新应用用 `cargo tauri icon` 重新生成（最少集含 `128x128@2x.png`）。

## 关窗语义（`STOP_SERVICES_ON_CLOSE`）

- `false`（默认）：关窗即退出壳，服务继续跑。UI 底部小字必须写明。
- `true`：拦截 `WindowEvent::CloseRequested` → `api.prevent_close()` → `ctl stop` → `app.exit(0)`。
  **不要**改用 `RunEvent::ExitRequested`：它触发时窗口已被销毁，`prevent_exit()` 会留下无窗口僵尸。
  完整推导见 `../../references/close-behavior.md`。

接自家项目时把它换成配置项（如 `close_behavior = "keep" | "stop"`），启动时读一次；
运行中重读会让 UI 文案与实际行为不一致。

## 这个示例**没有**包含的部分

- 编排内核（配置解析、依赖拓扑、PID 归属、原子状态、跨进程锁、日志 tail）——
  壳必须委托已有的 start/stop/status CLI，不要在这里手写进程管理。
- 多个 Web 入口共用一个窗口（`navigate` + 改标题）。只有一个入口时不需要。
- Windows UIA 真机验收脚本。交叉编译通过不等于验收通过。
