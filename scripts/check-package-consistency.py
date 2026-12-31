#!/usr/bin/env python3
"""跨包一致性门禁：三包 global-instruction 的共享策略面必须保持同步。

背景：zcode / claude-code / codex 三包共享 §0-§8 行为策略；§0-§8 的真源在
`shared/global-instruction/strategy.md`（宿主差异在 `hosts/<pkg>.md`），包内主文件是
渲染产物。该约定此前只靠文档提醒，已实测漂移（§5 canonical 命令清单三包不一、
claude 指南残留旧 § 标题引用）。本脚本把「应当一致」变成可执行检查，落实 §5
「重复纠错→结构化」：同一规则被写三遍，就用工具钉死，不靠嘴。

检查项：
  1. 渲染同步：三包主文件逐字节等于 shared/ 渲染结果（手改包文件 = FAIL，提示改真源）。
  2. §0-§8 策略面：宿主名/宿主目录/宿主机制槽位归一化后三包一致（捕获 hosts 错配）。
  3. 六份 playbook 三包一致（归一化文件名后逐字节）。
  4. 清单内共享 guides 宿主归一化后一致。
  5. templates/quality.just 三包逐字节一致。
  6. `§N.M` 交叉引用必须能在同包策略主文件中找到对应标题（§12 = live 本机适配豁免）。

用法：python3 scripts/check-package-consistency.py   （仓库根或任意目录均可）
退出码：0 全过；1 存在漂移。stdlib-only，Python 3.8+。
"""
import hashlib
import importlib.util
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHARED = ROOT / "shared" / "global-instruction"

sys.dont_write_bytecode = True  # exec_module 会写 __pycache__，门禁工具自身不留产物
_spec = importlib.util.spec_from_file_location("gi_render", SHARED / "render.py")
assert _spec and _spec.loader, f"cannot load {SHARED / 'render.py'}"
render_mod = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(render_mod)   # 只定义函数，不执行 main

# key -> (包目录, 主文件名, 宿主 home 前缀)
PKGS = {
    "zcode": ("zcode", "AGENTS.md", "~/.zcode"),
    "claude-code": ("claude-code", "CLAUDE.md", "~/.claude"),
    "codex": ("codex", "AGENTS.md", "$CODEX_HOME"),
}
GI = {k: ROOT / p / "global-instruction" for k, (p, _, _) in PKGS.items()}
MAIN = {k: GI[k] / fname for k, (_, fname, _) in PKGS.items()}

PLAYBOOKS = ["investigate", "fix", "build", "refactor-perf", "review-ship", "long-run"]
SHARED_GUIDES = [
    "decision-log.md",
    "verification.md",
    "pitfalls-generic.md",
    "workflow-conventions.md",
    "network-mirrors-cn.md",
    "cross-compile-windows-rust.md",
    "shared-machine-build-policy.md",
    "anti-rationalizations.md",
]

# §0-§8 中允许按宿主机制分叉的行：命中 (节号, 子串) 的行不参与一致性比较。
# 新增豁免必须写清是哪条机制差异，防止用豁免清单掩盖真漂移。
MECHANISM_EXEMPT = [
    (4, "按任务读对应 playbook"),        # playbook 安装路径写法
    (8, "判定优先级"),                  # /skill 与 $SkillName 调用语法（整行差异，无法从句抹平）
    (8, "子代理"),                      # 注入机制与默认策略各宿主不同
    (8, "Explore/Plan"),                # Claude 子代理不加载 CLAUDE.md
    # §0 base instructions、§7 attribution、§8 插件信任从句改由 normalize() 抹平：
    # 只忽略宿主专有从句，整行其余部分仍参与比较（比整行豁免保护更细）。
]


def normalize(text: str) -> str:
    for _, _, home in PKGS.values():
        text = text.replace(home, "~/.H")
    text = text.replace("AGENTS.md", "~CFG~").replace("CLAUDE.md", "~CFG~")
    # 宿主专有的可选从句：抹平后整行三包一致、核心规则仍受检
    text = text.replace("、Codex base instructions 中的直接指令", "")  # §0 (codex)
    text = text.replace("或 settings 设置了 `attribution`", "")         # §7 (claude)
    text = text.replace("不是直接工具，", "")                          # §8 (codex 插件信任)
    text = text.replace("需要用户批准", "需要 workspace trust")        # §8 (claude vs zcode/codex)
    return text


def policy_bodies():
    out = {}
    for k, f in MAIN.items():
        m = re.search(r"^## 0\..*?(?=^## 9\.)", f.read_text(encoding="utf-8"), re.M | re.S)
        if not m:
            sys.exit(f"FATAL: {f} 缺 §0..§9 段")
        out[k] = normalize(m.group(0)).splitlines()
    return out


def check_render_sync(fails):
    """包内主文件必须逐字节等于 shared/ 渲染结果；手改包文件在这里被抓。"""
    for key, (pkg, fname) in render_mod.PKGS.items():
        target = ROOT / pkg / "global-instruction" / fname
        if target.read_text(encoding="utf-8") != render_mod.render(key):
            fails.append(f"渲染失步（改 shared/global-instruction/ 后 --write）: {target.relative_to(ROOT)}")
    print(f"  1. 渲染同步: {len(render_mod.PKGS)} 包")


def check_policy(fails):
    bodies = policy_bodies()
    heads = {k: [i for i, l in enumerate(v) if re.match(r"^## \d+\.", l)] for k, v in bodies.items()}

    def kept_lines(k, sec):
        lines = bodies[k]
        idx = heads[k]
        start = next(i for i in idx if lines[i].startswith(f"## {sec}."))
        after = [i for i in idx if i > start]
        seg = lines[start: after[0] if after else len(lines)]
        out = []
        for l in seg:
            if any(frag in l for s, frag in MECHANISM_EXEMPT if s == sec):
                continue
            out.append(l)
        return out

    found = 0
    names = list(bodies)
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            for sec in range(0, 9):
                sa, sb = set(kept_lines(a, sec)), set(kept_lines(b, sec))
                for l in sorted(sa - sb):
                    if l.strip():
                        fails.append(f"§{sec} 漂移（仅 {a}）: {l[:90]}")
                        found += 1
                for l in sorted(sb - sa):
                    if l.strip():
                        fails.append(f"§{sec} 漂移（仅 {b}）: {l[:90]}")
                        found += 1
    print(f"  2. §0-§8 策略面: {found} 处漂移")


def md5(b: bytes) -> str:
    return hashlib.md5(b).hexdigest()[:10]


def check_identical(fails, files, label):
    # playbook/guides 里项目文件名（AGENTS.md vs CLAUDE.md）是合法宿主差异，先归一化再比
    hs = {k: md5(normalize(f.read_text(encoding="utf-8")).encode()) for k, f in files.items()}
    if len(set(hs.values())) != 1:
        fails.append(f"{label} 归一化后仍不一致: {hs}")


def check_playbooks(fails):
    for pb in PLAYBOOKS:
        check_identical(
            fails,
            {k: gi / "guides/playbooks" / f"{pb}.md" for k, gi in GI.items()},
            f"playbook {pb}.md",
        )
    print(f"  3. playbook: {len(PLAYBOOKS)} 份")


def check_shared_guides(fails):
    for g in SHARED_GUIDES:
        hs = {k: md5(normalize((gi / "guides" / g).read_text(encoding="utf-8")).encode())
              for k, gi in GI.items()}
        if len(set(hs.values())) != 1:
            fails.append(f"共享 guide {g} 归一化后仍不一致: {hs}")
    print(f"  4. 共享 guides: {len(SHARED_GUIDES)} 份")


def check_quality(fails):
    check_identical(
        fails,
        {k: gi / "templates/quality.just" for k, gi in GI.items()},
        "templates/quality.just",
    )
    print("  5. quality.just: 1 份×3 包")


HEAD_RE = re.compile(r"^#{2,4}\s+(\d+(?:\.\d+)?)\.?", re.M)
REF_RE = re.compile(r"§(\d+(?:\.\d+)?)")


def check_section_refs(fails):
    total = bad = 0
    for k, gi in GI.items():
        titles = set(HEAD_RE.findall(MAIN[k].read_text(encoding="utf-8")))
        for md in gi.rglob("*.md"):
            if "archive" in md.parts:
                continue
            total += 1
            text = md.read_text(encoding="utf-8", errors="ignore")
            for sec in sorted(set(REF_RE.findall(text))):
                if sec == "12":  # live 本机适配段：包文件里不存在，但全包合法引用它
                    continue
                if sec not in titles:
                    fails.append(f"陈旧引用 §{sec}: {md.relative_to(ROOT)}")
                    bad += 1
    print(f"  6. § 引用: {total} 个 md，{bad} 处陈旧")


def main():
    fails = []
    print("跨包一致性门禁:")
    check_render_sync(fails)
    check_policy(fails)
    check_playbooks(fails)
    check_shared_guides(fails)
    check_quality(fails)
    check_section_refs(fails)
    if fails:
        print("\n== FAIL ==")
        for f in fails:
            print("  -", f)
        return 1
    print("\n== PASS: 三包共享面零漂移 ==")
    return 0


if __name__ == "__main__":
    sys.exit(main())
