# 桌面应用生命周期：单实例 / 窗口状态 / 退出与子进程 / 日志

> 面向"便携 exe + 本地服务端"这类形态（SolWeaver 即此），官方插件优先，
> 自实现仅在不引入依赖更合适时使用。

## 1. 单实例（便携版必做）

**问题**：用户双击两次 exe 会跑两个进程，两个都尝试占用同一端口/数据目录，
出现"端口被占用""数据库锁"等诡异错误。

**官方方案**（`tauri-plugin-single-instance` 2.x，Rust ≥1.94）：

```toml
# src-tauri/Cargo.toml
tauri-plugin-single-instance = "2"
```

```rust
// 必须最先注册（插件按注册顺序执行）
tauri::Builder::default()
    .plugin(tauri_plugin_single_instance::init(|app, _argv, _cwd| {
        // 第二个实例被拦截时触发：把已有主窗口带到前台
        if let Some(w) = app.get_webview_window("main") {
            let _ = w.unminimize();
            let _ = w.show();
            let _ = w.set_focus();
        }
    }))
    // ... 其他插件与 invoke_handler
```

**自实现**（不想加依赖时）：Windows 命名互斥体（`CreateMutexW`，名字用
反向域名 + identifier），或"绑定固定本地端口当锁"。跨平台一致性差，
优先官方插件。

## 2. 窗口状态持久化（位置/尺寸）

`tauri-plugin-window-state` 2.x：`.plugin(tauri_plugin_window_state::Builder::default().build())`
即可自动保存/恢复所有窗口的位置与尺寸；也可手动 `app.save_window_state(StateFlags::all())`。
对便携软件体验提升明显，且零前端代码。

## 3. 退出与子进程级联（本项目踩过：强杀留孤儿）

- 正常退出：`RunEvent::Exit` 里 kill 自管子进程（我们已做）。
- **任务管理器强杀/崩溃**：`Exit` 不会触发，Windows 不会级联终止子进程 →
  子进程成孤儿占端口。**正解 = Windows Job Object**：

```rust
#[cfg(windows)]
fn assign_to_kill_on_close_job(child: &std::process::Child) -> std::io::Result<()> {
    use std::os::windows::io::AsRawHandle;
    use windows_sys::Win32::System::JobObjects::{
        AssignProcessToJobObject, CreateJobObjectW, SetInformationJobObject,
        JOBOBJECT_EXTENDED_LIMIT_INFORMATION, JobObjectExtendedLimitInformation,
        JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE,
    };
    unsafe {
        let job = CreateJobObjectW(std::ptr::null(), std::ptr::null());
        let mut info: JOBOBJECT_EXTENDED_LIMIT_INFORMATION = std::mem::zeroed();
        info.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
        SetInformationJobObject(
            job, JobObjectExtendedLimitInformation,
            &mut info as *mut _ as *mut _, std::mem::size_of_val(&info) as u32,
        );
        AssignProcessToJobObject(job, child.as_raw_handle() as _)?;
    }
    Ok(())
}
```

  Job 句柄随桌面进程关闭 → 内核杀掉 job 内全部进程；强杀也生效。
  （`windows-sys` 已在依赖树里，加 `features = ["Win32_System_JobObjects"]`。）
- 即使有 Job Object，仍要保留"外部运行中"判定：用户可能手动跑服务端。
- `kill_on_drop` 只覆盖正常 drop，不覆盖强杀——不能作为唯一保障。

## 4. 日志与崩溃

- `tauri-plugin-log` 2.x：`Builder::new().targets([...]).build()`，输出到
  stdout/文件/webview；适合内测收集。
- 启动早期（Tauri 初始化前）的 panic 抓不到——在 `main` 最前面装
  `std::panic::set_hook`，写文件后再继续。
- 便携软件日志放 `<exe目录>/logs` 或应用配置目录，别放 CWD（CWD 可能是
  用户任意目录）。

## 5. 多窗口约束

见 `local-lessons-solweaver.md`：同一进程第二个 webview 在 Windows
WebView2 上不稳定（0x8007139F），新页面优先应用内模态/路由。
