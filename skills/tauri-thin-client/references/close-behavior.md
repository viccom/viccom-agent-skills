# 关窗语义：`keep` 与 `stop` 的正确实现

本文只解决一个问题：**用户点窗口的 ×，后台服务停不停，以及怎么停才不会留下僵尸。**

## 裁决先行

| 取向 | 行为 | 适用 |
|---|---|---|
| `keep`（默认推荐） | 关窗即退出壳进程，服务继续跑，下次启动壳会认出它们已在运行 | 服务由编排器托管、有 PID 归属纪律；用户希望关掉启动器后业务仍在 |
| `stop` | 关窗 → 停止全部服务 → 退出 | 便携演示包、一次性环境 |

两种取向**必须**在 UI 底部用一句话写明。用户看不到这句话，就会在 `keep` 下以为服务挂了、
在 `stop` 下以为关窗不影响后台。

## 为什么不能用 `ExitRequested`（事故复盘）

直觉写法：

```rust
// ❌ 错误：看起来合理，实际留下无窗口僵尸
.run(|app, event| {
    if let tauri::RunEvent::ExitRequested { api, code, .. } = event {
        if code.is_none() && close_behavior == Stop {
            api.prevent_exit();
            spawn_blocking(move || {
                stop_services(...);
                app.get_webview_window("main").map(|w| w.destroy()); // 恒为 None
            });
        }
    }
})
```

tauri-runtime-wry 的真实顺序（`tauri-runtime-wry` `src/lib.rs`，`TaoWindowEvent::Destroyed` 分支）：

```text
窗口被用户关闭
  → TaoWindowEvent::Destroyed：windows.remove(id)         // 窗口已经没了
  → if windows.is_empty() { callback(RunEvent::ExitRequested{code: None}) }
  → 若 prevent：ControlFlow 继续跑                           // 事件循环不退出
```

所以 `ExitRequested` 触发时 `main` **必然已被移除**，`get_webview_window("main").destroy()`
是 no-op；`prevent_exit()` 又让循环继续 → 进程永久无窗口存活，服务也没人停。

## 正确实现

```rust
use tauri::{Manager, RunEvent, WindowEvent};
use std::sync::atomic::{AtomicBool, Ordering};

static STOPPING: AtomicBool = AtomicBool::new(false);

// 关窗语义在启动时读一次；运行中重读会让 UI 文案与实际行为不一致。
let behavior = read_close_behavior_once();
tauri::Builder::default()
    // ...
    .run(|app, event| {
        let tauri::RunEvent::WindowEvent {
            label,
            event: WindowEvent::CloseRequested { api, .. },
            ..
        } = event
        else {
            return;
        };
        if label != "main" || behavior != CloseBehavior::Stop {
            return; // keep：走默认关闭，壳退出，服务不动
        }
        api.prevent_close();                      // 先拦住这次关闭
        if STOPPING.swap(true, Ordering::SeqCst) {
            return;                               // 用户连点 × 只排一次停止
        }
        let handle = app.clone();
        update_task(&handle, |t| t.begin("stop", "正在停止后台服务…"));
        tauri::async_runtime::spawn_blocking(move || {
            let _ = stop_services(&config, None, &mut |_| {});
            handle.exit(0);                       // 真正退出
        });
    });
```

要点：

1. **拦截的是 `WindowEvent::CloseRequested`**，此时窗口还在，`prevent_close()` 有效。
2. **只拦主窗口**：业务窗口（`web`）的 × 应保持默认行为——关掉业务页不应停服务。
   如果业务窗口也能是"最后一个窗口"，且你希望关它也退出壳，另加 `Destroyed` 计数逻辑，
   但**不要**把停服务挂在它上面。
3. **停完用 `app.exit(0)` 退出**。它会触发 `ExitRequested{code: Some(0)}`——所以若你
   另有 `ExitRequested` 守卫，必须判 `code.is_none()`，否则会在退出路径上再拦一次。
   推荐根本不挂 `ExitRequested`。
4. **`AtomicBool` 防重入**：停服务可能要数秒，用户会连点 ×。
5. **停服务放 `spawn_blocking`**：`stop_services` 会等子进程退出（最长 `stop_timeout_ms`），
   在 UI 线程上做会让窗口"未响应"。
6. 停服务期间把进度写到任务状态（"正在停止 X（PID n）…"），否则用户看到的是窗口卡住不动。

## Linux/macOS 的额外注意

- **macOS**：点红色关闭按钮默认**只关窗口不退出进程**（应用仍在 Dock）。`keep` 语义天然成立；
  `stop` 语义若希望关窗即停服务，上面的 `CloseRequested` 路径同样有效。若产品希望"关窗=退出应用"，
  还需要处理 `RunEvent::ExitRequested` 或 `WindowEvent::Destroyed` 后 `app.exit(0)`，
  这与"停不停服务"是两件事，别混在一起。
- **Linux**：桌面环境差异大（GNOME/KDE/Cinnamon 对"最后一个窗口关闭"的处理不同），
  以真机为准；本规范的所有断言集都是 Windows 口径。

## 配套 UI 文案

- `keep`：`关闭窗口不会停止服务；停止请点「停止全部」。`
- `stop`：`关闭本窗口会停止全部后台服务。`

这两句从配置派生（`snapshot.close_behavior`），不要硬编码其中一种。
