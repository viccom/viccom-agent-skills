# 决策记录

> 记录跨层级冲突与执行风险的裁决（格式：日期 / 冲突双方 / 采纳裁决 / 风险）。由全局 AGENTS.md「冲突与风险的报告义务」条款要求维护。

## 2026-11-11 本机 ZCode 全局指令安装：仓库「不覆盖本机源文件」约定 vs 用户「设置和更新本机环境」指令

- **冲突双方**：
  - 仓库根 `AGENTS.md` 与 `zcode/global-instruction/README.md`：本机源文件 `~/.zcode/AGENTS.md` 保持原样，不要用仓库副本覆盖它。
  - 用户指令（2026-11-11 会话）：参考仓库 zcode 全局指令体系，设置和更新当前环境中的 zcode。
- **采纳裁决**：合并式安装（就此冲突询问用户未获答复，按推荐项执行并在此记录）——以仓库可移植版 `AGENTS.md`（§0-§10 编号化规范）为主体，本机旧版（103 行事故沉淀式，与仓库版零共同行）的独有活知识并入为 §11 执行模式与委派、§12 命令与工具执行纪律，以及 §0/§2.2/§6/§9 的内嵌条目；机器事实（Windows/Git Bash 别名陷阱、WSL Ubuntu-24.04、Clash 代理与镜像）迁入新建的 `~/.zcode/machine-profile.md`。同时完整安装 SEDS.md（v2.1→v2.2）、guides/×6、templates/×8、validate.sh。旧文件备份于 `~/.zcode/backup/global-instruction-20261111/`。合并版 19985B，满足 validate.sh 的 20000B 体积门。
- **风险**：
  - 本机合并版与仓库可移植版自此分叉；只更新一边会漂移。若要将合并成果回流仓库，需按 `zcode/global-instruction/README.md` 维护流程再可移植化（去机器事实、跑 validate.sh）。
  - 在 `~/.zcode/` 安装位置跑 `validate.sh` 有 2 条预期 FAIL（`machine-profile.md` 存在性检查、`cli/plugins/` 官方插件缓存的链接误报），属包设计在「安装到含运行时数据的目录」场景下的已知矛盾，非安装缺陷——仓库副本实测 33 checks 0 failures。
  - 改动发生时已开启的 ZCode 会话仍加载旧版 AGENTS.md，新版自下一个会话生效。
- **回滚**：`cp ~/.zcode/backup/global-instruction-20261111/AGENTS.md ~/.zcode/backup/global-instruction-20261111/SEDS.md ~/.zcode/ && rm -rf ~/.zcode/guides ~/.zcode/templates ~/.zcode/validate.sh ~/.zcode/machine-profile.md`

## 2026-12-23 ZCode 全局指令升级到 4.2.1 基线：仓库「整包目录 + live 同步门禁」设计 vs 本机旧「摊平合并安装」

- **冲突双方**：
  - 仓库 `zcode/global-instruction/README.md`「安装后自检」与「live 重建配方」、`AGENTS.md` §11、`validate.sh` 的 live 同步门禁、根 `AGENTS.md`：安装位置按 `~/.zcode/global-instruction/`，live = 包全文 + `## 12. 本机适配`。
  - 包内 `README.md`「完整安装」/「卸载」、`AGENTS.md` §4/§9 的相对路径引用、`templates/env-check.example.sh`：仍按旧做法把包内容摊平复制到 `~/.zcode/`。本机 2026-11-11 的安装正是这个布局，所以同步门禁在本机从未运行过。
  - 用户指令（2026-12-23 会话）：检查 zcode 路径的全局指令体系是否符合 ZCode，升级本机已安装的那套，有问题先改进再升级。
- **采纳裁决**：
  1. 以「整包目录」为规范布局，修正包内 3 处摊平假设（README 完整安装/卸载、`AGENTS.md` 的 playbook 与 `SEDS.md` 路径、env-check）；`validate.sh` 识别旧式合并布局并给出迁移指引，链接扫描只扫包自身文件。
  2. 本机迁移：`~/.zcode/global-instruction/` 放 pristine 包；`~/.zcode/AGENTS.md` = 包全文 + `## 12. 本机适配`；新建 `~/.zcode/skill-routing.md`；旧摊平副本移入 `backup/global-instruction-20261223/merged-layout/`。
  3. 旧 live 的本机专属规则 31 行用脚本按行号原样搬入 §12（覆盖检查 0 缺失）；共享策略由包改写吸收。只改写了 1 行：`analyze_image` 在 4.2.1 运行时不存在，图片分析改为下载后 Read 或 `image-understanding`。
  4. 包内事实修正（均按本机 ZCode 4.2.1.11467 Windows bundle 亲验）：删去不存在的 `attribution` 配置引用；`MEMORY.example.md` 改为 4.2.1 的「正文两段 + 索引自动生成」格式；hook 事件补 `PermissionRequest`（共 7 个）；`anti-rationalizations.md` 两处过时的 § 标签；新增 `templates/skill-routing.example.md`；`zcode/prompt-design.md` 补 4.2.1 的记忆、hook、子代理快照三条复核结论。
  5. 未请示即做的判断（均可逆）：布局迁移；§12 头部的层级条款（§12 不得突破 §1/§2 与 §3 L2 边界的 MUST 底线）。
- **风险**：
  - live 26539B，高于包自身的 20000B 目标。那是 `validate.sh` 对**包**的门槛，不是 ZCode 的硬限制；硬限制是单文件 100 KiB（已亲验）。
  - §12 的「收口检查点 → commit 至干净状态」原文保留，与包 §2「只在被要求时提交」有张力，现由 §12 头部条款约束（不得突破 MUST）；是否给该条加限定语待用户裁决。
  - `web_reader` MCP 工具在本会话可用，但配置来源没有定位到；§12 的检索规则点名了它。
  - 新 live 尚未在**新开的顶层会话**里端到端观察到（子代理拿的是父会话的指令快照，无法用来验证）；依据是运行时代码 + 磁盘文件校验。
  - 并发的 Codex 会话同时在改 `codex/`、根 `AGENTS.md`/`README.md` 与三个包的 `validate.sh`（CRLF 计数修正）；本次对共享文件只做定点修改，未触碰其内容。
  - 改动发生时已开启的 ZCode 会话（含其派出的子代理）仍用旧版指令，新版自下一个顶层会话生效。
- **回滚**：

  ```bash
  cp ~/.zcode/backup/global-instruction-20261223/AGENTS.md ~/.zcode/AGENTS.md
  rm -rf ~/.zcode/global-instruction ~/.zcode/skill-routing.md
  mv ~/.zcode/backup/global-instruction-20261223/merged-layout/{SEDS.md,validate.sh,guides,templates} ~/.zcode/
  ```
