---
name: tauri-thin-client
description: Tauri 2 薄客户端/桌面启动器（便携包双击即用、壳编排后台多服务并托管其 Web 入口）的开发规范与事故清单。当用户要求做桌面壳、launcher、薄客户端、托盘入口、把 CLI 编排器包成双击 GUI、便携包桌面体验时使用。即便用户没提 "Tauri"，只要是 "GUI 启动后台服务组合 + 在应用内打开 Web 页面" 类需求也应使用。纯前端页面或纯 CLI 工具不适用。
---

# Tauri 2 薄客户端开发规范

薄客户端 = 一个小 GUI 窗口：检测环境 → 启停后台服务（委托已有编排器）→ 打开业务页面。
价值全在**不重做**：编排、PID 纪律、Web UI 都复用现有资产，壳只有几百行。
本规范来自三轮真机/实测交付（SolWeaver 2026-11、UERP-rs 2026-12、simulator-v2 desktop-console 2026-12），
所有"铁律"后面都有一条真实事故。

## 0. 开工前四问（先裁决再写码）

1. **编排器在哪？** 壳只做「按钮 → 编排器子命令 → 探活 → 开窗口」。若项目没有现成
   start/stop/status CLI，**先做 CLI，再套壳**——绝不在壳里手写进程管理（双份权威实现必然漂移）。
   推荐：编排内核做成独立 crate，CLI 二进制与 Tauri 壳都依赖它（`assets/minimal` 只含壳层，
   内核部分见 §3 末尾的参考）。
2. **关窗停不停服务？** 必须显式裁决并写进 UI 底部小字。默认推荐**不停**（服务由编排器
   托管、有 PID 归属纪律）；选"停"才需要拦截关闭请求——**实现方式见 §1 铁律 6，这一条极易写错**。
   这个裁决应该是**配置项**（`close_behavior = keep | stop`），不是源码常量；minimal 示例为了
   保持自包含用了 `const STOP_SERVICES_ON_CLOSE`，接自家项目时换成配置并在启动时读一次。
3. **页面是内嵌 Web UI（加载 http://127.0.0.1:port）还是壳自带 UI？** 已有 Web 门户就
   `WebviewUrl::External` 直开，零前端重构；壳自带 UI 只做启动器本身。
4. **多个 Web 入口时开几个窗口？** 先问用户。默认**所有入口共用一个窗口**（已存在则
   `navigate` + 改标题 + 聚焦）；按入口各开一窗会让用户点三次得到三个弹窗。

## 1. 七条铁律（每条都是真机/实测返工换来的）

1. **所有 `#[tauri::command]` 一律 `async fn`**，阻塞工作包 `tauri::async_runtime::spawn_blocking`。
   非 async 命令里 `WebviewWindowBuilder::build()` 实测**白屏死锁**（tauri#13092 + 官方文档明告）；
   同步命令里的慢 IO（探活/子进程等待）实测让窗口"未响应、再点假死"。
   **推论**：`async fn` 里 `.await` 之后**紧接着**的同步代码仍然跑在 async 运行时上——
   任何文件读、进程枚举、网络探活都必须整体放进 `spawn_blocking`，不能只把「最慢的那一行」挪进去。
2. **给子进程喂"文件"，不喂"管道"**。Windows 上 std 把管道句柄标可继承，子命令 spawn 的
   **常驻服务**继承写端副本 → `Command::output()` 永不 EOF → 永久假死。正解：stdout/stderr 各落
   一个文件 + `try_wait()` 轮询 + 超时 `kill()`。超时杀的是编排进程，不动常驻服务。
3. **长任务必须有反馈三件套**：每步耗时（后端记**每一步**的起始秒，换步时重置）+ 每步预期耗时文案
   （"首次含模型下载可达 10 分钟"）+ **提前解禁**（第一个服务一监听就允许进它的入口并自动弹出，
   不等整条依赖链/收尾类慢步骤跑完）。任务进行中重复点击由互斥守卫即时 toast 拒绝，不排队。
4. **别给窗口加 `additionalBrowserArgs`**（除非 E2E 专用变体）。它变更要求换 WebView2
   `data_directory`，实测是第二起白屏事故源；调试用 CDP 端口也只在临时构建里加、用完删。
5. **互斥守卫必须是一把锁内的 check-and-set**。`if task.running { return }` 与 `task.begin()`
   分两次加锁 = TOCTOU：两个并发 invoke 都能通过检查（见 §1 铁律 3 的"重复点击"）。
   同理，**CLI 与壳共享状态文件时必须有跨进程锁**（`create_new` 锁文件 + PID 存活判陈旧），
   否则两个终端同时 `start` 会复制整棵进程树，而 `stop` 只认最后一次写入的 PID，其余全成孤儿。
6. **关窗停服务：拦截 `RunEvent::WindowEvent { CloseRequested { api, .. } }`，
   `api.prevent_close()` → 停服务 → `app.exit(0)`。绝对不要用 `RunEvent::ExitRequested`。**
   tauri-runtime-wry 在最后一个窗口 `Destroyed` **之后**才发 `ExitRequested{code: None}`——那时窗口
   已从 store 移除，`get_webview_window("main").destroy()` 恒为 no-op，而 `api.prevent_exit()` 让事件
   循环继续跑 ⇒ **进程永久无窗口存活**。另一个坑：`app.exit(0)` 自己也会触发
   `ExitRequested{code: Some(0)}`，所以若同时挂了 `ExitRequested` 守卫，必须判 `code.is_none()`。
   加 `AtomicBool` 防用户连点关闭排进两次停止。完整最小实现见 [references/close-behavior.md](references/close-behavior.md)。
7. **`auto_start` / `auto_open` 是配置契约，写了就必须接通。** 定义了字段、README 承诺了"就绪后自动
   打开"，但前端零引用 = 死配置（本次交付的 P0 之一）。`auto_open` 在默认入口**健康后**触发一次，
   窗口被用户关掉后不重复弹。

## 2. 工程骨架

- **独立 Cargo 工程**（`apps/xxx-desktop/src-tauri`），根 workspace `exclude`——Tauri 依赖
  不进主锁文件与 CI 矩阵（Linux runner 没有 WebView 库）。同时把它的 `cargo test`/`clippy`
  显式加进 `just gate` 之类的总门禁，否则 `exclude` 之后它就成了没人跑的孤儿。
- `src-tauri/gen/schemas/` 是 `tauri-build` 的**生成物**，加进 `.gitignore`（与 `target/` 同列）。
- `bundle.active: false`：便携包场景不产安装器，`cargo build --release` 即得可用 exe
  （裸 build 产物名 = crate 名；要 `productName` 名就用 `cargo tauri build` 或在发布脚本里改名）。
- 插件与注册顺序：`tauri-plugin-single-instance` **最先**注册（第二实例置顶已有窗口），
  然后 `tauri-plugin-window-state`（记忆几何）。single-instance 回调要**回退聚焦任一存活窗口**——
  主窗口已关、业务窗口还在时，只找 `main` 会什么都不发生，看起来像程序坏了。
- **`window-state` 会记住旧尺寸**：改版调大默认尺寸后，老用户（含开发机自己）仍看旧窗口——
  删 `%APPDATA%\<identifier>\.window-state.json`（macOS `~/Library/Application Support/...`），
  或在代码里做带版本号的几何重置。发布说明里要写。
  版本化重置的实现时机：**必须在窗口创建/插件恢复之前**比较 rev（恢复后再删就来不及了）；
  升级时别改 `identifier`，否则状态文件换路径、旧文件变孤儿。
- capabilities 里把**所有**会创建的窗口 label 列进 `windows`（漏了 → 建窗口/调用被权限拒）。
  注意：远程页面的 Origin 是 `Remote`，**没有 `remote.urls` 的能力永远匹配不上远程窗口**——
  别写 `web-*` 之类"看起来覆盖了"的死配置。
- 图标最少集：`32x32.png`、`128x128.png`、`128x128@2x.png`、`icon.ico`（可脚本生成）。
- **依赖精确 pin**（`=`），至少 tauri/tauri-build/插件三件套：写 `"2.12.5"` 会被解析成
  2.13.1，review 时文档与 lock 对不上。

## 3. 关键实现模式

最小可运行示例（实测等价于交付形态，Windows release 编译通过）：[assets/minimal/](assets/minimal/)
——壳层骨架：探活/落文件子进程/超时/互斥任务/async 建窗/单实例/窗口状态。**它不含关窗停服务与
多入口共用窗口**，那两条见 [references/close-behavior.md](references/close-behavior.md) 与 §0 第 4 问。

编排内核（配置解析、依赖拓扑、PID 归属、原子状态、日志 tail）的完整可运行参考是
simulator-v2 的 `apps/desktop-console/core`（本次交付物）；下面只列最容易漏的点：

- **部署根解析**：env 覆盖 → **CLI 优先 CWD、GUI 优先 exe 目录向上 ≤3 级**。别只按 exe 找：
  用户 `cd` 到另一份配置目录执行 `consolectl status` 时会静默操作错误的包。也别向上找太多级，
  会命中无关父目录的同名 `console.toml`。
- **状态文件原子写**（临时文件 + `rename`）：`fs::write` 中途崩溃留下空/半截文件，
  `load_state` 静默回退成"没在跑"，下次 `start` 就复制一份服务。
- **spawn 之前探可写**（创建目录 + 写一个探针文件）；**spawn 之后先落 state 再把子进程交给
  回收线程**，落盘失败当场 `kill + wait`。否则会出现"start 报错、进程还在跑、status 却说 stopped"。
- **PID 归属按路径比对**（`state.program` vs `exe()`/`cmd[0]`，处理 Linux `(deleted)` 后缀与
  Windows 大小写），裸程序名才退回映像名；只比映像名会在 PID 复用时误杀另一个同名进程。
- **`terminate` 结束前校验进程确已死亡**，杀失败返回 `Err`，别无条件 `Ok` 后删 state 报"已停止"。
- **日志 tail 读字节 + `from_utf8_lossy`**：按固定偏移 seek 会切在多字节字符中间，
  `read_to_string` 直接失败、缓冲区为空——中文日志超过 32 KiB 时恰好是最需要看的时候看不到。
- **进程探活用定向刷新**（`refresh_processes_specifics(Some(&[pid]))`），不要每次 `System::new_all()`：
  启动期每 180 ms、UI 每 5 s 一次，机器进程多时每次枚举 20–60 ms。
- **HTTP 健康检查循环读到 `\r\n`**：状态行可能被拆包，单次 read 64 字节会偶发误判不健康。
- **探活两档**：状态条用网关**已确认存在**的 health 端点（路径以实测为准，别编一个 `/health`
  当契约）；**async 命令/建窗口前用纯 std TCP 连一下**（快、无 blocking 依赖）。
- 子进程 `CREATE_NO_WINDOW`（0x0800_0000），否则每次按钮弹黑框。
- 前端轮询 `task_state`（~900ms）而非事件推送：实现最薄，断线自愈天然成立。
- 输出回显只留尾部 ~12 行，进度区内部滚动，外层 `overflow:hidden` 永不出页面滚动条。
- 报错用内联错误条，不要 `alert()`（阻塞式弹窗，且无法被自动化断言）。
- 启用 `withGlobalTauri` 时给本地页一个 CSP（`default-src 'self'; connect-src 'self' ipc: http://ipc.localhost`），
  `csp: null` 只应在明确需要时使用。

## 4. 真机验收断言集（Windows）

写一个 UIA 脚本（`System.Windows.Automation`）驱动，全部可自动化：

| 断言 | 方法 | 白屏/卡死时的失败形态 |
|---|---|---|
| 页面已渲染 | 窗口 `Descendants ≥ 8`，抓特征文案 | 白屏 = `Descendants=1` |
| 启动期不假死 | 循环 `IsHungAppWindow(hwnd)` 恒 false | 同步命令阻塞调用线程 → true（机制口径见 §1） |
| 冷启动端到端 | 编排器 stop → UIA 点「启动」→ 业务按钮在限时内解禁 | 管道假死 → 永不解禁 |
| 重复点击守卫 | 任务中再点启动 → 即时返回/提示，无冻结 | 无守卫 → 队列或重入 |
| 交付字节=测过字节 | 三处（构建产物/包根/repo 预置）sha256 一致 | 改了源码没重建就覆盖 |
| 关窗停服务 | `close_behavior=stop` 下点 × → 进程在限时内退出、端口释放、无孤儿 | 挂错事件 → 无窗口僵尸进程 |
| 多入口单窗口 | 连点 3 个入口 → `web` label 的窗口恰好 1 个，URL/标题随之切换 | 按入口开窗 → 3 个弹窗 |

**Linux 构建机上没有 WebView**：`webkit2gtk-4.1`/`glib-2.0` 缺失时原生 Tauri 编不过，
用 `cargo xwin build --release --target x86_64-pc-windows-msvc` 交叉编译，但**交叉编译通过 ≠ 验收通过**：
上表所有断言只能在 Windows 真机跑，汇报时必须把"未在真机验证"的条目单独列出。
`lld-link` 的 `LNK4099`（MSVC 系统 pdb 缺失）是调试信息告警，不是错误。

**截图工具会骗人**：PrintWindow(PW_RENDERFULLCONTENT) 对加载远程 http 的 WebView2 合成面
返回**全白**（对 `data:`/本地页正常）——白屏先按真 bug 查（用 UIA 元素数 + CopyFromScreen
抓屏），**禁止**拿"截图工具限制"当解释收尾。

## 5. 发布包接入

- 新鲜度口径与仓内其他 exe 一致：打包机有 cargo → 无条件走权威构建脚本；无 cargo →
  核对预置 exe 与构建产物 sha 一致且不比 src/前端资源新，否则 die（宁可失败不打旧壳）。
- **target 目录用 `cargo metadata` 解析**，不要硬编码 `target/release`：全局 `CARGO_TARGET_DIR`
  或 per-package 配置会让拷贝步骤静默拷到旧产物。拷贝后逐个文件比 sha256。
- 壳放**包根**（与 `.cmd` 控制台兜底入口并存），README"三步开始"以壳为首选。
- 依赖声明：WebView2 Runtime（Win10 1803+ 系统自带；更老的机器给 `.cmd`/浏览器兜底路径）。
- README 里写清「同一时刻只用一种启动方式（壳 / 脚本 / CLI）」，端口冲突时用户才知道为什么起不来。

## 6. 已知生态分歧（遇到时怎么判）

- **第二个 WebviewWindow 是否可靠**：SolWeaver（tauri 2.4/wry 0.50）实测三连败
  （0x8007139F），退路=同源页面用**应用内全屏模态 iframe**；UERP（tauri 2.13/wry 0.58）
  async 命令内 `External` 建窗实测稳定。判据：**先真机验一次**；败了不恋战，改 iframe 模态
  或升级 tauri 小版本重试。
- **多入口优先共用一个窗口**：`WebviewWindow::navigate(url)`（2.13）直接复用同一 WebView 实例，
  `window-state` 记忆的几何继续生效；"关旧窗再建新窗"会丢几何并闪烁。
- **iframe 退路的前提检查**：业务页若是 `http://127.0.0.1:port` 的跨源页，iframe 能否嵌入
  取决于网关的 `X-Frame-Options` / CSP `frame-ancestors`——先实测再决定，不允许则退到
  **系统浏览器打开**（`tauri-plugin-opener`）或壳内单窗导航。
- 新组合先做 **10 次开/关 spike**（含关窗后按 label 复用重开）再投入完整 UI；把 tauri/wry
  精确版本与 spike 结果记进仓库文档，升级小版本重跑。

## 7. 审查清单（交付前自检）

按 [references/review-checklist.md](references/review-checklist.md) 逐项过一遍；它来自一次
完整代码审查，每一条都对应一个被复现的真实缺陷（并发复制进程树、只读目录谎报 stopped、
UTF-8 边界空日志、CWD 配置被忽略等）。
