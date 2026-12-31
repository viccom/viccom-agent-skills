#!/usr/bin/env bash
# 仓库级质量门禁：AGENTS.md「自检清单」中可机检项的唯一执行入口。
# 用法：bash scripts/repo-check.sh          （从仓库根或任意目录运行均可）
# 退出码：0 全过；1 任一 FAIL。
#
# 为什么存在（§5「重复纠错→结构化」）：自检清单此前是 AGENTS.md 里 10 步散文，
# 远端提交连续两次收录技能时漏更索引——同一纠正出现第二次，就做成脚本，不再靠嘴。
# 判断类检查（frontmatter 语义、能力边界描述）仍以 AGENTS.md 为准，本脚本只钉死机械项。
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

fails=0
ok()   { printf 'PASS %s\n' "$*"; }
bad()  { printf 'FAIL %s\n' "$*"; fails=$((fails+1)); }
FIRST_PARTY=(skills/1panel-ops skills/article-to-blog-publisher skills/tauri-thin-client)

# 1. 自有技能 Python 语法（ast.parse 不落 __pycache__）
if python3 -c 'import ast,sys; [ast.parse(open(f).read(), f) for f in sys.argv[1:]]' \
   skills/1panel-ops/scripts/*.py 2>/dev/null; then
  ok "python syntax 1panel-ops"
else
  bad "python syntax 1panel-ops"
fi

# 2. 自有技能脚本执行位
if [ -z "$(find skills/1panel-ops/scripts -name '*.py' ! -perm -u+x -print 2>/dev/null)" ]; then
  ok "1panel-ops scripts exec bits"
else
  bad "1panel-ops scripts missing exec bit: $(find skills/1panel-ops/scripts -name '*.py' ! -perm -u+x)"
fi

# 3. 自有技能本机标识残留（允许回环地址与 example 域；AGENTS.md 硬性约定 1）
leak=$(grep -rnE '([0-9]{1,3}\.){3}[0-9]{1,3}|[a-z0-9-]+\.(com|top|cn|net|org)' \
  "${FIRST_PARTY[@]}" 2>/dev/null \
  | grep -vE "example\.(com|test)|127\.0\.0\.1|github\.com|licenses?\.githubusercontent|schema\.tauri\.app|www\.w3\.org|json-schema\.org|@2x")
if [ -z "$leak" ]; then
  ok "first-party env identifiers"
else
  bad "first-party env identifiers:"; printf '%s\n' "$leak" | sed 's/^/    /'
fi

# 4. frontmatter：全部技能有 ---/name；自有技能 name 必须与目录名一致
#    （第三方技能按上游原样收录，目录名简化在 SOURCES.md 备案，不强制 name==dir）
fm=$(python3 - <<'PY'
import pathlib, re
FIRST = {"1panel-ops", "article-to-blog-publisher", "tauri-thin-client"}
bad = []
for sp in sorted(pathlib.Path("skills").glob("*/SKILL.md")):
    t = sp.read_text(errors="ignore")
    if not t.startswith("---"):
        bad.append(f"{sp}: no frontmatter"); continue
    m = re.search(r'^name:\s*"?([A-Za-z0-9._-]+)"?\s*$', t.split("---", 2)[1], re.M)
    if not m:
        bad.append(f"{sp}: no name:")
    elif sp.parent.name in FIRST and m.group(1) != sp.parent.name:
        bad.append(f"{sp}: name {m.group(1)} != dir {sp.parent.name}")
print("\n".join(bad))
PY
)
if [ -z "$fm" ]; then
  ok "frontmatter name==dir ($(ls -d skills/*/ | wc -l) skills)"
else
  bad "frontmatter:"; printf '%s\n' "$fm" | sed 's/^/    /'
fi

# 5. 数量与索引一致性：磁盘目录数 = README 总数 = 中英两表合计 = 完整索引并集
cnt=$(python3 - <<'PY'
import pathlib, re
disk = {p.name for p in pathlib.Path("skills").iterdir() if p.is_dir()}
n = len(disk)
idx = pathlib.Path("README.md").read_text()
errs = []
for pat, what in [
    (r"仓库现有 \*\*(\d+) 个技能\*\*", "CN total"),
    (r"contains \*\*(\d+) skills\*\*", "EN total"),
]:
    m = re.search(pat, idx)
    if not m or int(m.group(1)) != n:
        errs.append(f"{what}: {m.group(1) if m else 'missing'} != disk {n}")
for m in re.finditer(r"\|\s*\*\*(?:合计|Total)\*\*\s*\|\s*\*\*(\d+)\*\*", idx):
    if int(m.group(1)) != n:
        errs.append(f"table total {m.group(1)} != disk {n}")
sec = idx.split("#### 完整索引")[1].split("### 快速开始")[0]
listed = set(re.findall(r"`([a-z0-9][a-z0-9._-]*)`", sec))
miss, extra = sorted(disk - listed), sorted(x for x in listed - disk if x in disk or "-" in x)
extra = [x for x in listed - disk if x not in {"lispking","samber","obra","antfu","mcollina","anthropics"}]
if miss:  errs.append(f"index missing: {miss}")
if extra: errs.append(f"index unknown: {extra}")
print("; ".join(errs))
PY
)
if [ -z "$cnt" ]; then
  ok "README counts & full index sync"
else
  bad "count/index: $cnt"
fi

# 5b. 第三方来源与许可清单存在（内容新鲜度靠人工对账，见 AGENTS.md 判断项）
if test -s third-party/SOURCES.md && test -d third-party/licenses; then
  ok "third-party lists present"
else
  bad "third-party/SOURCES.md or licenses/ missing"
fi

# 6. 未解决冲突标记（排除展示字面量的 validate.sh 自身）
markers=$(git grep -nE '^(<<<<<<<|>>>>>>>)' -- . ':!*/validate.sh' ':!scripts/repo-check.sh' | head -5)
if [ -z "$markers" ]; then
  ok "no conflict markers"
else
  bad "conflict markers:"; printf '%s\n' "$markers" | sed 's/^/    /'
fi

# 7. 构建产物残留（git 未跟踪 + 磁盘存在）
art=$(find . -name '__pycache__' -o -name '*.pyc' | grep -v '^\./\.git/' | head -5)
if [ -z "$art" ]; then
  ok "no build artifacts"
else
  bad "build artifacts (delete before commit):"; printf '%s\n' "$art" | sed 's/^/    /'
fi

# 8. 已跟踪文件的机器标识（AGENTS.md 自检 10；排除 skills/、archive/、validate.sh）
idres=$(git grep -nE '(/ho[m]e/|/Use[r]s/|(^|[^A-Za-z0-9._-])/ro[o]t/|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}|127\.0\.0\.1:[0-9]{2,5}|192\.168\.|(^|[^0-9])10\.[0-9]+\.[0-9]+\.[0-9]+)' \
  -- . ':!skills' ':!*/global-instruction/archive/*' ':!*/validate.sh' | head -5; true)
if [ -z "$idres" ]; then
  ok "tracked machine identifiers"
else
  bad "tracked machine identifiers:"; printf '%s\n' "$idres" | sed 's/^/    /'
fi

# 9. 三套可移植策略包自检（JSON/shell/链接/密钥/预算/门禁回归）
for p in zcode claude-code codex; do
  if out=$(bash "$p/global-instruction/validate.sh" 2>&1); then
    ok "$p validate.sh ($(printf '%s' "$out" | grep -oE 'PASS: [0-9]+ checks, 0 failures' | tail -1))"
  else
    bad "$p validate.sh:"; printf '%s\n' "$out" | grep '^FAIL' | sed 's/^/    /'
  fi
done

# 10. 跨包一致性门禁（playbook / 共享 guides / § 引用；§0-§8 漂移已被渲染门禁取代）
if out=$(python3 scripts/check-package-consistency.py 2>&1); then
  ok "cross-package consistency"
else
  bad "cross-package consistency:"; printf '%s\n' "$out" | grep '  - ' | sed 's/^/    /'
fi

# 11. 单源渲染门禁：三包主文件必须等于 shared/ 渲染结果（§0-§8 唯一真源）
if out=$(python3 shared/global-instruction/render.py --check 2>&1); then
  ok "shared/ render in sync (single source)"
else
  bad "shared/ render drift（改策略请改 shared/global-instruction/strategy.md + hosts/ 再 --write）:"
  printf '%s\n' "$out" | grep -E '^(DRIFT|FAIL)' | sed 's/^/    /'
fi

echo
if [ "$fails" -eq 0 ]; then
  echo "PASS: repo-check 10/10"
  exit 0
else
  echo "FAIL: repo-check，$fails 项未过"
  exit 1
fi
