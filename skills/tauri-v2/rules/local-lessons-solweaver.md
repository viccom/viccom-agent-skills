# SolWeaver 本地补充：Tauri 2 实战事故清单（2026-11-30）

> 来源：SolWeaver 桌面版（Tauri 2.13 / tauri-cli 2.12.6 / wry 0.58.2）一天内
> 连续踩坑的实测记录。**做桌面端任务前先读本文件**；上游 rules/ 是通用
> 最佳实践，这里是"会直接让人返工的真实坑"。

## 0. 三条铁律（违反必翻车）

1. **发版构建永远走 `cargo tauri build`（或项目固化脚本），绝不用
   `cargo build --release` 代替打包。**
   - `cargo tauri build` 才会执行 `beforeBuildCommand` 重建前端并重新嵌入；
   - 前端产物是**编译期嵌入**（release），`cargo build` 的增量缓存可能
     不重编已删除的模块、也不重新嵌入新 dist → 得到"旧二进制+新前端"
     混合体（实测：包内 exe 仍含已删除命令，点手册弹空白窗口、无法关闭）。
2. **同一进程不要创建第二个 webview 窗口。** 需要多窗口/新页面时优先
   应用内模态（iframe/路由/对话框）。
3. **发版产物必须有断言**：exe 时间 > dist 全部文件；exe 内嵌资源哈希 ==
   dist index.html 引用；exe 不含已删命令黑名单。参考
   `SolWeaver/tools/pack_desktop.sh`。

## 1. 构建与打包

- **E2E/调试变体与正式版共用 `target/release` 会互相覆盖**：用 overlay
  config（`cargo tauri build --config tauri.e2e.conf.json`）时必须设
  不同的 `mainBinaryName`（如 `SolWeaver-E2E`），否则最后一次构建把正式
  产物覆盖成带调试端口的版本。
- **debug vs release 嵌入语义不同**：debug 构建 rust-embed 从磁盘实时读
  dist（改前端不必重编 Rust）；release 编译期嵌入（改前端必须重建）。
  别用 debug 验证过的结论推断 release 产物。
- **调试端口**：`WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS` 环境变量会被
  Tauri 自己设置的 `additionalBrowserArgs` 覆盖——要开 CDP 必须写进
  window 配置（`additionalBrowserArgs: "... --remote-debugging-port=9223"`），
  且只用于 E2E 变体。
- 桌面壳不入 workspace（根 Cargo.toml 的 `workspace.exclude`），`cargo
  clean -p <pkg>` 可精准清掉本包强制重编。

## 2. 窗口与 webview（本会话最大的坑）

- **`target="_blank"` 默认被拒绝**：Tauri runtime 的 new-window handler
  默认返回 `None`（Deny），WebView2 里点外链/手册"没有任何反应"。
  要新窗口必须在配置里声明 `onNewWindow`（AllowTauriWindow/AllowDefault），
  但见下一条——不推荐。
- **自建第二个 `WebviewWindow` 屡试屡败**（实测三种写法）：
  1. 同步 `#[tauri::command]` 里 `WebviewWindowBuilder::build()` → **死锁**
     （invoke 永不返回，界面"点了没反应"）；
  2. 改 `async fn`（跑在 tokio）→ `HRESULT(0x8007139F) 组或资源的状态
     不是执行请求操作的正确状态`；
  3. `run_on_main_thread` 投递回主线程 → 仍报 0x8007139F。
  源码依据：`tauri-runtime-wry` 的 `additional_browser_args` 按 webview
  传参，而 wry 的 `create_environment` 在 Windows 上**每个 webview 各调
  一次 `CreateCoreWebView2EnvironmentWithOptions`**——同进程第二个
  webview 的 environment 创建不稳定。
  **正解：应用内全屏模态 iframe**（`<div class=overlay><iframe src=同源页面>`），
  零新 webview，100% 可靠（SolWeaver 手册即此方案，8 项真机断言通过）。
- **命令执行线程**（源码 `tauri-macros/command/wrapper.rs`）：默认
  `ExecutionContext::Async`，非 async 函数走 **sync_threadpool**（不是
  主线程，不卡 UI）；`ExecutionContext::Blocking` 才在主线程。长耗时
  轮询可以留在同步命令里，但**创建窗口**必须在主线程且别在命令里做。
- **子进程托管**：桌面壳拉起的子进程在 `RunEvent::Exit` 里 kill；桌面版
  被任务管理器强杀时 Windows 不级联，子进程会成孤儿占端口——下次启动要
  允许"外部运行中"的实例照样可连接（不要把它当错误 return）。
  **根治正解 = Windows Job Object（KILL_ON_JOB_CLOSE）**，见
  `desktop-lifecycle.md` §3。

## 2.5 官方插件清单（本项目该用而未用，2026-11-30 核实）

| 需求 | 官方插件 | 说明 |
|---|---|---|
| 单实例（便携版双击两次） | `tauri-plugin-single-instance` 2.x | 最先注册；回调里聚焦主窗口。要求 Rust ≥1.94 |
| 窗口位置/尺寸记忆 | `tauri-plugin-window-state` 2.x | 一行 plugin 注册即生效 |
| 日志/崩溃 | `tauri-plugin-log` 2.x | 配 panic hook 抓启动早期错误 |
| 打开链接/文件 | `tauri-plugin-opener` 2.x | 不要为此起子进程 |
| 随包分发辅助程序 | shell 插件 sidecar + `bundle.externalBin` | 仅 bundle 模式有效；便携模式自己复制 |

取舍：本项目的本机服务端用自管理进程（同级目录语义 + 用户可替换），
但**应补 Job Object 级联**；单实例建议接入官方插件。

## 3. 前端与 IPC

- `window.__TAURI__` 只有 `app.withGlobalTauri: true` 时才注入；否则用
  `@tauri-apps/api` 的 `invoke`。**自定义命令（`#[tauri::command]` +
  `generate_handler!`）不受 capability 限制**——源码核实：包装器只透传
  `acl`、不校验；capability 只管 core/plugin 命令。但 `withGlobalTauri`
  关掉时前端拿不到任何全局。
- 命令执行上下文与阻塞调用详见 `ipc-advanced.md`（sync_threadpool /
  async / 主线程三档，`spawn_blocking` 用法）。
- 前端判断"是否在桌面壳"不要靠 UA：构建期注入 `VITE_DESKTOP=1`
  （vite define），web 构建零变化。
- hash 路由：桌面 webview 没服务端回退，必须 `createWebHashHistory()`。

## 4. 测试

- **CDP 只能驱动带调试端口的 E2E 变体**；正式 exe 无法 CDP。
  E2E 变体与正式版必须同源（同一 dist + 同一 Rust 代码），只差窗口标题
  与调试参数。
- **UIAutomation 的 InvokePattern 对 WebView2 内 `<a>` 不可靠**（绕过
  DOM click，表现为"点了没反应"）——验证真实点击要用**鼠标坐标事件**
  （SetCursorPos + mouse_event），或 CDP `page.locator(...).click()`。
- 断言"没有新窗口"：比较 UIA 窗口树数量前后一致；断言主程序存活：
  `Get-Process -Id`。

## 5. 发布形态

- 目标机需 **WebView2 运行时**（Win10/11 一般已具备）；便携 exe 未签名
  → 首次运行 SmartScreen 提示，文档要写明。
- 便携目录必须可写（数据目录默认 `<exe目录>\solweaver-data`，不要放
  Program Files）。
