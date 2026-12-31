# Sidecar 与外部进程：官方方式与自管理的取舍

## 1. 官方 Sidecar（随包分发的辅助程序）

Tauri 2 官方支持把外部二进制打进 bundle 并调用：

```jsonc
// tauri.conf.json
{
  "bundle": {
    "externalBin": ["binaries/my-helper"]   // 实际文件名需带 target triple 后缀：
                                            // binaries/my-helper-x86_64-pc-windows-msvc.exe
  }
}
```

```rust
// 需要 tauri-plugin-shell 2.x 与 capabilities: "shell:allow-execute"（按 scope）
use tauri_plugin_shell::ShellExt;
let cmd = app.shell().sidecar("my-helper")?.args(["--root", dir]);
let (mut rx, _child) = cmd.spawn()?;
```

适用：程序是"应用的组成部件"，且希望由 Tauri 管理分发/权限。
注意：
- `bundle.active=false`（仅便携 exe）时 **externalBin 不会被打包**——
  侧车只在 bundle 阶段复制；便携模式要自己把辅助 exe 放同级目录；
- sidecar 的权限走 capabilities（`shell:allow-execute` + scope），**与
  自定义命令相反**；
- sidecar 进程生命周期同样不自动级联（见 Job Object）。

## 2. 自管理进程（本项目采用）

场景：便携目录里 `sw-server.exe` 与主程序同级、用户可自行替换/手动启动。
用 `std::process::Command` 直连更合适（不依赖 shell 插件权限，路径语义
由便携目录决定）：

```rust
#[cfg(windows)]
fn spawn_hidden(exe: &Path, args: &[&str]) -> std::io::Result<std::process::Child> {
    use std::os::windows::process::CommandExt;
    const CREATE_NO_WINDOW: u32 = 0x0800_0000; // 不弹控制台
    std::process::Command::new(exe)
        .args(args)
        .creation_flags(CREATE_NO_WINDOW)
        .spawn()
}
```

要点（实战）：
1. **隐藏控制台**：`CREATE_NO_WINDOW`（0x0800_0000），否则黑窗一闪或长驻；
2. **就绪判定**：spawn 后轮询 `GET /healthz`（本机 HTTP 服务），超时要
   kill 并报错，不要只看进程存活；
3. **外部实例判定**：端口已被同程序占用（healthz 200）→ 标记"外部运行中"，
   不重复拉起，**且允许连接**（不要当错误 return——本项目踩过）；
4. **只停自己拉起的**：记 PID/Child 句柄；外部实例不给"停止"按钮（不误杀）；
5. **强杀级联**：给子进程挂 Windows Job Object（`desktop-lifecycle.md` §3）；
6. **退出兜底**：`RunEvent::Exit` 里 kill 一次；`kill_on_drop` 只覆盖正常 drop；
7. 子进程输出重定向到日志文件（`<数据目录>/server.log`），不要继承父进程
   stdio 到无控制台的 GUI 进程（部分环境会阻塞/丢日志）。

## 3. 何时不要用 sidecar/自 spawn

- 只是"打开一个网页/文件" → 用 `tauri-plugin-opener`（不要起子进程）；
- 只是"跑一次命令并拿输出" → shell 插件 `Command::new` + scope 白名单；
- 需要长期后台服务（本项目）→ 自管理 + Job Object + healthz 探活。

## 4. 打包检查（便携模式）

- 辅助 exe 与主 exe 同级 → 打包脚本显式复制并校验存在；
- 目标机架构一致（x86_64）；依赖 VC 运行时的辅助程序要确认可分发；
- 卸载/删除时先停服务（或靠 Job Object 保证不残留）。
