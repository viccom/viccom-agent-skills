//! 薄客户端最小示例：壳只编排一个外部 CLI（myctl start/stop/status），
//! 就绪后开业务窗口。~150 行，覆盖 5 条铁律（全 async / 文件代管道 / 超时 /
//! 用时+提前解禁 / 单实例+状态记忆）。改 ctl 名（myctl.exe）、PORT、URL 即可接自家编排器。

use serde::Serialize;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Mutex;
use std::time::Duration;
use tauri::{Manager, RunEvent, WebviewUrl, WebviewWindowBuilder, WindowEvent};

const PORT: u16 = 8180; // ← 改：业务网关端口（生产代码应从 env 文件解析）

/// `false` = keep（默认，关窗不停服务）；`true` = stop（关窗时停止服务再退出）。
/// 这必须是显式裁决：见 references/close-behavior.md。
const STOP_SERVICES_ON_CLOSE: bool = false;
static STOPPING: AtomicBool = AtomicBool::new(false);

pub struct AppState(pub Mutex<Task>);

#[derive(Serialize, Clone, Default)]
pub struct Task {
    pub running: bool,
    pub kind: String,    // "start" | "stop"
    pub step: String,
    pub message: String,
    pub outcome: String, // "" | "ok" | "failed"
    pub step_since: u64, // 前端据此显示"已 Ns"
    pub ready: bool,     // 服务一监听即 true：业务按钮提前解禁
}

fn now() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0)
}

fn root() -> Option<PathBuf> {
    let exe = std::env::current_exe().ok()?.parent()?.to_path_buf();
    let mut cur: Option<&Path> = Some(exe.as_path());
    for _ in 0..4 {
        let d = cur?;
        if d.join("myctl.exe").is_file() { return Some(d.to_path_buf()); }
        cur = d.parent();
    }
    None
}

fn up() -> bool {
    // 纯 std TCP 探活：async 上下文里禁用 reqwest::blocking（会 panic）
    use std::net::{SocketAddr, TcpStream};
    format!("127.0.0.1:{PORT}").parse::<SocketAddr>()
        .map(|a| TcpStream::connect_timeout(&a, Duration::from_millis(500)).is_ok())
        .unwrap_or(false)
}

/// 铁律 2：输出落**文件**绝不接管道（常驻孙进程继承管道写端 → output() 永不 EOF）。
/// try_wait + 超时：宁杀编排进程（不动常驻服务），不假死。
fn ctl(dir: &Path, args: &[&str], timeout: Duration) -> Result<String, String> {
    use std::process::Stdio;
    let tag = format!("thin-{}-{}", std::process::id(), now());
    let out = std::env::temp_dir().join(format!("{tag}.out"));
    let ferr = std::env::temp_dir().join(format!("{tag}.err"));
    let mut c = Command::new(dir.join("myctl.exe"));
    c.args(args).current_dir(dir).stdin(Stdio::null())
        .stdout(Stdio::from(std::fs::File::create(&out).map_err(|e| e.to_string())?))
        .stderr(Stdio::from(std::fs::File::create(&ferr).map_err(|e| e.to_string())?));
    #[cfg(windows)]
    { use std::os::windows::process::CommandExt; c.creation_flags(0x0800_0000); } // 不弹黑框
    let mut ch = c.spawn().map_err(|e| format!("无法执行 myctl：{e}"))?;
    let t0 = std::time::Instant::now();
    let st = loop {
        match ch.try_wait().map_err(|e| e.to_string())? {
            Some(s) => break s,
            None if t0.elapsed() > timeout => {
                let _ = ch.kill(); let _ = ch.wait();
                return Err(format!("myctl {} 超时 {}s（编排进程已中止，服务未受影响）", args.join(" "), timeout.as_secs()));
            }
            None => std::thread::sleep(Duration::from_millis(300)),
        }
    };
    let mut text = std::fs::read_to_string(&out).unwrap_or_default();
    text.push_str(&std::fs::read_to_string(&ferr).unwrap_or_default());
    let _ = std::fs::remove_file(&out); let _ = std::fs::remove_file(&ferr);
    let tail = text.lines().rev().take(12).collect::<Vec<_>>().into_iter().rev().collect::<Vec<_>>().join("\n");
    if st.success() { Ok(tail) } else { Err(tail) }
}

fn set(app: &tauri::AppHandle, f: impl FnOnce(&mut Task)) {
    let s = app.state::<AppState>();
    let mut t = s.0.lock().unwrap_or_else(|p| p.into_inner());
    f(&mut t);
}

// ---- 命令：铁律 1，全部 async ----

#[tauri::command]
async fn detect() -> (bool, bool) { (root().is_some(), up()) }

#[tauri::command]
async fn task_state(app: tauri::AppHandle) -> Task {
    app.state::<AppState>().0.lock().unwrap_or_else(|p| p.into_inner()).clone()
}

#[tauri::command]
async fn start_system(app: tauri::AppHandle) -> Result<(), String> {
    if app.state::<AppState>().0.lock().map(|t| t.running).unwrap_or(false) {
        return Err("已有任务在执行".into()); // 铁律 3：重复点击即时拒绝
    }
    let dir = root().ok_or("未找到 myctl.exe（请放在包根）")?;
    set(&app, |t| *t = Task { running: true, kind: "start".into(), step: "start".into(),
        message: "拉起服务…（慢环境可能数分钟）".into(), step_since: now(), ..Default::default() });
    tauri::async_runtime::spawn_blocking(move || {
        let fin = |ok: bool, m: String| { let a = app.clone(); set(&a, |t| { t.running = false;
            t.outcome = if ok {"ok".into()} else {"failed".into()}; t.message = m; }); };
        let step = |n: &str, m: &str| { let a = app.clone(); set(&a, |t| { t.step = n.into();
            t.step_since = now(); if !m.is_empty() { t.message = m.into(); } }); };
        if up() { fin(true, "服务已在运行".into()); return; }
        match ctl(&dir, &["start"], Duration::from_secs(300)) {
            Ok(_) => {}
            Err(e) => { fin(false, e); return; }
        }
        { let a = app.clone(); set(&a, |t| t.ready = true); } // 铁律 3：提前解禁
        step("index", "收尾（索引等）——业务已可进入");
        match ctl(&dir, &["index"], Duration::from_secs(300)) {
            Ok(_) => fin(true, format!("就绪：http://127.0.0.1:{PORT}/")),
            Err(e) => fin(false, format!("收尾失败：{e}")),
        }
    });
    Ok(())
}

#[tauri::command]
async fn stop_system(app: tauri::AppHandle) -> Result<(), String> {
    if app.state::<AppState>().0.lock().map(|t| t.running).unwrap_or(false) {
        return Err("已有任务在执行".into());
    }
    let dir = root().ok_or("未找到 myctl.exe")?;
    set(&app, |t| *t = Task { running: true, kind: "stop".into(), step: "stop".into(),
        message: "停止服务…".into(), step_since: now(), ..Default::default() });
    tauri::async_runtime::spawn_blocking(move || {
        let r = ctl(&dir, &["stop"], Duration::from_secs(120));
        let a = app; set(&a, |t| { t.running = false;
            match r { Ok(_) => { t.outcome="ok".into(); t.message="已停止。".into(); }
                      Err(e) => { t.outcome="failed".into(); t.message=e; } } });
    });
    Ok(())
}

#[tauri::command]
async fn services_status() -> Result<String, String> {
    tauri::async_runtime::spawn_blocking(|| {
        let dir = root().ok_or("未找到 myctl.exe")?;
        ctl(&dir, &["status"], Duration::from_secs(60))
    }).await.map_err(|e| e.to_string())?
}

/// 铁律 1：建窗必须 async（同步命令里 build() 实测白屏死锁）。
async fn open(app: tauri::AppHandle, label: &'static str, path: &str, title: &str) -> Result<(), String> {
    if let Some(w) = app.get_webview_window(label) { let _ = w.set_focus(); let _ = w.show(); return Ok(()); }
    if !up() { return Err("服务未运行：请先点「启动」".into()); }
    let url: tauri::Url = format!("http://127.0.0.1:{PORT}{path}").parse().map_err(|_| "地址非法".to_string())?;
    WebviewWindowBuilder::new(&app, label, WebviewUrl::External(url))
        .title(title).inner_size(1440.0, 900.0).min_inner_size(1024.0, 640.0).center()
        .build().map_err(|e| e.to_string())?;
    Ok(())
}

#[tauri::command]
async fn open_app(app: tauri::AppHandle) -> Result<(), String> { open(app, "app", "/", "业务系统").await }

pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|app, _, _| { // 单实例最先注册
            // 主窗口可能已关、业务窗口还在：回退聚焦任一存活窗口，否则第二次启动像没反应。
            let fallback = app.webview_windows().into_values().next();
            let target = app.get_webview_window("main").or(fallback);
            if let Some(w) = target { let _ = w.unminimize(); let _ = w.show(); let _ = w.set_focus(); }
        }))
        .plugin(tauri_plugin_window_state::Builder::default().build()) // 改默认尺寸后记得清状态文件
        .manage(AppState(Mutex::new(Task::default())))
        .invoke_handler(tauri::generate_handler![detect, task_state, start_system, stop_system, services_status, open_app])
        .build(tauri::generate_context!())
        .expect("启动失败")
        .run(|app, event| {
            // 铁律 6：关窗停服务必须挂 CloseRequested，**不能**挂 ExitRequested——
            // 后者触发时窗口已被 Destroyed 移除，prevent_exit() 只会留下无窗口僵尸。
            let RunEvent::WindowEvent { label, event: WindowEvent::CloseRequested { api, .. }, .. } = event else { return };
            if label != "main" || !STOP_SERVICES_ON_CLOSE { return; } // keep：默认关闭，服务不动
            api.prevent_close();
            if STOPPING.swap(true, Ordering::SeqCst) { return; } // 用户连点 × 只排一次
            let handle = app.clone();
            set(&handle, |t| *t = Task { running: true, kind: "stop".into(), step: "stop".into(),
                message: "关闭窗口：正在停止服务…".into(), step_since: now(), ..Default::default() });
            tauri::async_runtime::spawn_blocking(move || {
                if let Some(dir) = root() { let _ = ctl(&dir, &["stop"], Duration::from_secs(120)); }
                handle.exit(0); // 真正退出；不要再 prevent_exit
            });
        });
}
