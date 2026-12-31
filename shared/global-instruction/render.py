#!/usr/bin/env python3
"""渲染三包策略主文件：shared/strategy.md（§0-§8 单源）+ hosts/<pkg>.md（槽位/头尾）。

背景（§5「重复纠错→结构化」）：§0-§8 共享策略此前在三包各存全文，已实测漂移两次。
现在 shared/strategy.md 是策略正文的唯一源；包内主文件是**生成物，不要手改**。

用法：
  python3 shared/global-instruction/render.py            # 渲染到 --out 目录（默认打印路径）
  python3 shared/global-instruction/render.py --write    # 写回三包主文件
  python3 shared/global-instruction/render.py --check    # 渲染并逐字节比对包内文件，漂移即 FAIL
宿主槽位（调用语法、attribution、子代理机制…）只在 hosts/<pkg>.md 里出现；
新增槽位必须属于该宿主的真实机制差异，否则应改 strategy.md 本体。
stdlib-only，Python 3.8+。
"""
import argparse
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent          # shared/global-instruction/
ROOT = HERE.parent.parent                                # 仓库根
PKGS = {  # 宿主 key -> (包目录, 主文件名)
    "zcode": ("zcode", "AGENTS.md"),
    "claude-code": ("claude-code", "CLAUDE.md"),
    "codex": ("codex", "AGENTS.md"),
}

BLOCK_SLOTS = {"SUBAGENT_LINES"}    # 多行块槽位：内容前后各补一个换行


def parse_host(path: pathlib.Path):
    """hosts/<key>.md：`KEY=value` 变量区 + `--- NAME ---` 多行区块（HEAD/SUBAGENT/TAIL）。"""
    vars_, blocks, cur = {}, {}, None
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("--- ") and line.endswith(" ---"):
            cur = line[4:-4].strip()
            blocks[cur] = []
            continue
        if cur is not None:
            blocks[cur].append(line)
        else:
            if not line.strip():
                continue
            k, _, v = line.partition("=")
            vars_[k.strip()] = v
    return vars_, {k: "\n".join(v).strip("\n") for k, v in blocks.items()}


def render(key: str) -> str:
    host_path = HERE / "hosts" / f"{key}.md"
    vars_, blocks = parse_host(host_path)
    text = (HERE / "strategy.md").read_text(encoding="utf-8")
    for name, body in blocks.items():
        if name in ("HEAD", "TAIL"):
            continue
        slot = "{" + "{" + name + "}" + "}"
        if slot in text:
            text = text.replace(slot, body)
    for k, v in vars_.items():
        text = text.replace("{{" + k + "}}", v)
    head = blocks.get("HEAD", "")
    tail = blocks.get("TAIL", "")
    out = f"{head}\n\n{text.strip()}\n\n{tail}\n"
    leftover = [m for m in __import__("re").findall(r"\{\{[A-Z_]+\}\}", out)]
    if leftover:
        sys.exit(f"FATAL: {host_path}: 未填槽位 {sorted(set(leftover))}")
    return out


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group()
    g.add_argument("--write", action="store_true", help="写回三包主文件")
    g.add_argument("--check", action="store_true", help="与包内文件比对，漂移即非零退出")
    ns = ap.parse_args()
    drift = []
    for key, (pkg, fname) in PKGS.items():
        target = ROOT / pkg / "global-instruction" / fname
        got = render(key)
        if ns.write:
            target.write_text(got, encoding="utf-8")
            print(f"wrote {target}")
        elif ns.check:
            cur = target.read_text(encoding="utf-8")
            if cur != got:
                drift.append(target)
                print(f"DRIFT {target}")
            else:
                print(f"synced {target}")
        else:
            print(target)
    if ns.check:
        if drift:
            print("\nFAIL: 包内主文件与 shared/ 源不一致——改 §0-§8 请改 shared/global-instruction/strategy.md 后 --write")
            return 1
        print("\nPASS: 三包主文件均由 shared/ 单源渲染一致")
    return 0


if __name__ == "__main__":
    sys.exit(main())
