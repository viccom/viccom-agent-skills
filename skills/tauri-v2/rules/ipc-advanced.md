# IPC 深入：命令执行上下文 / 阻塞调用 / 状态 / 错误 / 事件

> 以下结论对照 tauri 2.13 源码（`tauri-macros/src/command/wrapper.rs`、
> `tauri/src/ipc/*`）核实。

## 1. 命令的执行上下文（关键，别猜）

| 写法 | 执行位置 | 适用 |
|---|---|---|
| `#[tauri::command] fn foo()` | **sync threadpool**（非主线程、非 tokio） | 短小同步逻辑 |
| `#[tauri::command] async fn foo()` | tokio worker | IO / 等待 |
| `#[tauri::command(blocking)]` 或 `ExecutionContext::Blocking` | **主线程** | 必须主线程且极短的调用 |

- 源码：`wrapper.rs` 里 `ExecutionContext::Async if !asyncness => "sync_threadpool"`，
  `ExecutionContext::Blocking => "sync"`。
- 推论：**同步命令不会卡 UI**（长轮询占一个线程池线程，可接受）；
  但**主线程专属操作**（如某些窗口/平台 API）放到 async/线程池里可能
  死锁或报错——建窗口的坑见 `local-lessons-solweaver.md`。
- 同步命令里不要 `block_on` 需要 reactivity 的 Tauri API（会等主线程）。

## 2. 阻塞库与 async 命令

`reqwest::blocking`、文件大 IO、`std::thread::sleep` 不要直接写在
`async fn` 命令里（阻塞 tokio worker，轻则变慢重则饿死运行时）：

```rust
#[tauri::command]
async fn probe(port: u16) -> Result<bool, String> {
    tauri::async_runtime::spawn_blocking(move || {
        reqwest::blocking::Client::builder()
            .timeout(std::time::Duration::from_millis(1200))
            .build().ok()
            .and_then(|c| c.get(format!("http://127.0.0.1:{port}/healthz")).send().ok())
            .map(|r| r.status().is_success())
            .unwrap_or(false)
    })
    .await
    .map_err(|e| e.to_string())
}
```

## 3. 状态管理

```rust
struct State(Mutex<Option<Child>>);
tauri::Builder::default().manage(State(Mutex::new(None)));
```

- 锁内不要做长操作（持锁阻塞其他 invoke）；`lock()` 返回 `Result`，
  poison 要处理（`map_err`），不要 `unwrap` 让命令 panic。
- 跨命令共享用 `Arc<Mutex<_>>` 或 `manage`（Tauri 已包一层 Arc）。
- 状态在 `RunEvent::Exit` 里也要能取到（`app.state::<T>()`）。

## 4. 错误返回

- 命令返回 `Result<T, E>`，`E: Serialize`（`String` 或 `thiserror` +
  `impl Serialize`）；前端 `invoke` 的 reject 即错误串。
- **命令里 panic 会毒化后续调用**，所有 io/port 操作用 `Result` + `?`。
- 错误信息要可操作（"同级目录未找到 sw-server.exe"，不是 "io error"）。

## 5. 事件与进度（长任务）

- `app.emit("stage", payload)` + 前端 `listen("stage", cb)`（需
  `withGlobalTauri` 或 `@tauri-apps/api/event`）。
- 高频进度用 `tauri::ipc::Channel<T>` 参数（命令签名里声明），比全局
  事件更省、天然与本次调用绑定。
- 完成后发 `done` 事件；前端组件卸载时 `unlisten`。

## 6. 参数命名

Rust `snake_case` 参数 ↔ 前端 `camelCase`（Tauri 自动转换）；
`#[tauri::command(rename_all = "snake_case")]` 可关掉转换。传结构体时
字段名同样规则，踩过一次就会全站 400。

## 7. Capability 与自定义命令（源码结论）

- **`#[tauri::command]` + `generate_handler!` 注册的应用命令默认即可被前端
  调用，不需要在 capabilities 里声明**（`generate_handler!` 生成的包装器
  只透传 `acl`，不校验）；capabilities 管的是 **core / 插件命令**。
- 因此：桌面壳自己的业务命令（本机服务启停等）无需改 capabilities；
  一旦用了插件（shell/fs/dialog/updater…），必须按插件文档声明权限，
  否则调用报 "not allowed"。
