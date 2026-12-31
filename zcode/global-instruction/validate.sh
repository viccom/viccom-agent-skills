#!/usr/bin/env bash
# Validate the portable ZCode global-instruction package.
# Usage: bash validate.sh [--no-integration]
# Exits non-zero on any hard failure. Optional checks are skipped when tools are absent.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
NO_INTEGRATION="${1:-}"
# 规范安装布局是整包目录 ~/.zcode/global-instruction/；包文件直接摊在 ~/.zcode/ 是旧式合并布局
MERGED=0
if [ "$ROOT" = "$HOME/.zcode" ]; then MERGED=1; fi
fails=0
checks=0
tmp=""
trap 'if [ -n "$tmp" ]; then rm -rf "$tmp"; fi' EXIT

pass() {
  printf 'PASS %s\n' "$*"
  checks=$((checks + 1))
}
fail() {
  printf 'FAIL %s\n' "$*"
  fails=$((fails + 1))
  checks=$((checks + 1))
}
skip() { printf 'SKIP %s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }

section "required files"
for f in \
  AGENTS.md SEDS.md validate.sh \
  guides/spec-driven-workflow.md \
  guides/workflow-conventions.md \
  guides/anti-rationalizations.md \
  guides/skill-authoring.md \
  guides/cross-compile-windows-rust.md \
  guides/network-mirrors-cn.md \
  guides/shared-machine-build-policy.md \
  guides/pitfalls-generic.md \
  guides/agent-brief.md \
  guides/decision-log.md \
  guides/verification.md \
  guides/playbooks/investigate.md \
  guides/playbooks/fix.md \
  guides/playbooks/build.md \
  guides/playbooks/refactor-perf.md \
  guides/playbooks/review-ship.md \
  guides/playbooks/long-run.md \
  templates/README.md \
  templates/machine-profile.example.md \
  templates/MEMORY.example.md \
  templates/mcp.example.json \
  templates/hooks.example.json \
  templates/plugins.example.json \
  templates/quality.just \
  templates/env-check.example.sh \
  templates/skill-routing.example.md; do
  if [ -s "$ROOT/$f" ]; then pass "file: $f"; else fail "missing/empty: $f"; fi
done

section "repo-only files"
if [ -d "$ROOT/archive" ]; then
  for f in README.md archive/README.md; do
    if [ -s "$ROOT/$f" ]; then pass "file: $f"; else fail "missing/empty: $f"; fi
  done
else
  skip "archive/ not installed; validating portable subset"
fi

section "JSON"
if command -v python3 >/dev/null 2>&1; then
  shopt -s nullglob
  jsons=("$ROOT"/templates/*.json)
  shopt -u nullglob
  if [ "${#jsons[@]}" -eq 0 ]; then
    fail "no JSON templates found"
  else
    for f in "${jsons[@]}"; do
      if python3 -m json.tool "$f" >/dev/null 2>&1; then
        pass "json: ${f#"$ROOT"/}"
      else
        fail "json: ${f#"$ROOT"/}"
      fi
    done
  fi
else
  skip "python3 not found; JSON checks skipped"
fi

section "shell syntax"
for f in "$ROOT"/*.sh "$ROOT"/templates/*.sh; do
  [ -e "$f" ] || continue
  if bash -n "$f"; then pass "bash -n: ${f#"$ROOT"/}"; else fail "bash -n: ${f#"$ROOT"/}"; fi
done

section "justfile"
if command -v just >/dev/null 2>&1; then
  if just --justfile "$ROOT/templates/quality.just" --list >/dev/null 2>&1; then
    pass "just --list: templates/quality.just"
  else
    fail "just --list: templates/quality.just"
  fi
else
  skip "just not found; justfile check skipped"
fi

section "portable policy"
if [ -s "$ROOT/AGENTS.md" ]; then
  # Budget is enforced on the LF-normalized (committed) byte count. A CRLF
  # checkout (core.autocrlf=true) adds one byte per line and must not fail.
  bytes=$(tr -d '\r' <"$ROOT/AGENTS.md" | wc -c)
  raw_bytes=$(wc -c <"$ROOT/AGENTS.md")
  if [ "$MERGED" = 1 ]; then
    # 合并布局下本文件是 live 适配版：只计 "## 12. " 之前的包策略部分
    bytes=$(python3 - "$ROOT/AGENTS.md" <<'PY' 2>/dev/null || echo "$bytes"
import pathlib, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
print(len(text.split("\n## 12. ", 1)[0].encode("utf-8")) + 1)
PY
    )
  fi
  if [ "$bytes" -le 20000 ]; then pass "AGENTS.md size: ${bytes}B <= 20000B (on-disk ${raw_bytes}B)"; else fail "AGENTS.md size: ${bytes}B > 20000B (on-disk ${raw_bytes}B)"; fi
fi
if grep -RIn 'ai-memory' "$ROOT/AGENTS.md" "$ROOT/guides" "$ROOT/templates" >/dev/null 2>&1; then
  fail "portable policy/guides/templates mention ai-memory"
else
  pass "no ai-memory dependency in policy/guides/templates"
fi
if grep -RIn 'CLAUDE\.md' "$ROOT/SEDS.md" "$ROOT/guides" >/dev/null 2>&1; then
  fail "SEDS/guides still target CLAUDE.md"
else
  pass "SEDS/guides do not target CLAUDE.md"
fi
if grep -RIn '分层指令文件' "$ROOT/AGENTS.md" "$ROOT/guides" >/dev/null 2>&1; then
  fail "stale layered-instruction claim (ZCode loads only the nearest AGENTS.md)"
else
  pass "no layered-instruction claim"
fi
if [ "$MERGED" = 1 ]; then
  skip "~/.zcode/machine-profile.md belongs in the merged layout (not a package file)"
elif [ -e "$ROOT/machine-profile.md" ]; then
  fail "machine-profile.md must not be committed"
else
  pass "no real machine-profile.md in package"
fi

section "machine-specific data"
scan_paths=("$ROOT/AGENTS.md" "$ROOT/SEDS.md" "$ROOT/guides" "$ROOT/templates")
if [ -f "$ROOT/README.md" ]; then
  scan_paths+=("$ROOT/README.md")
fi
# 家目录绝对路径、私网 IP、/root、邮箱、回环端口；示例一律用 ~ 与 <placeholder>
ENV_RE='(/home/|/Users/|/opt/|192\.168\.|(^|[^0-9])10\.[0-9]+\.[0-9]+\.[0-9]+|172\.(1[6-9]|2[0-9]|3[01])\.|(^|[^A-Za-z0-9._-])/root/|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}|127\.0\.0\.1:[0-9]{2,5})'
if grep -RInE "$ENV_RE" "${scan_paths[@]}" >/dev/null 2>&1; then
  fail "machine-specific identifier found in portable files"
else
  pass "no machine-specific identifier in portable files"
fi

section "secrets"
if grep -RInE '(AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,})' \
  "${scan_paths[@]}" >/dev/null 2>&1; then
  fail "secret-like string found in portable files"
else
  pass "no secret-like strings in portable files"
fi

section "archive secrets"
if [ -d "$ROOT/archive" ]; then
  if grep -RInE '(AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,})' \
    "$ROOT/archive" >/dev/null 2>&1; then
    fail "secret-like string found in archive"
  else
    pass "no secret-like strings in archive"
  fi
else
  skip "archive/ not installed"
fi

section "archive identifiers"
if [ -d "$ROOT/archive" ]; then
  if grep -RInE '(/home/|/Users/|(^|[^A-Za-z0-9._-])/root/|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}|127\.0\.0\.1:[0-9]{2,5}|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)' \
    "$ROOT/archive" >/dev/null 2>&1; then
    fail "machine identifier found in archive (scrub before commit)"
  else
    pass "no email/private IP/loopback port/home path in archive"
  fi
else
  skip "archive/ not installed"
fi

section "identifier regex regression"
re_tmp=$(mktemp)
printf '%s\n' '/root/.claude/x' 'someone@example.com' 'http://127.0.0.1:3425/v1' 'http://192.168.1.10/' >"$re_tmp"
if [ "$(grep -cE "$ENV_RE" "$re_tmp")" -eq 4 ]; then
  printf '%s\n' '~/.claude/projects/<project-slug>/' 'http://127.0.0.1:9' '192.0.2.10' 'example.com/mcp' 'root/x' >"$re_tmp"
  if grep -qE "$ENV_RE" "$re_tmp"; then
    fail "identifier regex rejects placeholders/example values"
  else
    pass "identifier regex catches /root, email, loopback port, private IP; placeholders pass"
  fi
else
  fail "identifier regex misses a planted identifier"
fi
rm -f "$re_tmp"

section "markdown links"
if command -v python3 >/dev/null 2>&1; then
  if python3 - "$ROOT" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
# 只扫包自己的文件：合并布局下 ROOT 还含 machine-profile/skill-routing 与运行时数据
local_files = {"machine-profile.md", "skill-routing.md"}
md_files = [p for p in root.glob("*.md") if p.name not in local_files]
for sub in ("guides", "templates"):
    if (root / sub).is_dir():
        md_files.extend((root / sub).rglob("*.md"))
broken = 0
for md in sorted(md_files):
    text = md.read_text(encoding="utf-8", errors="replace")
    in_fence = False
    for lineno, line in enumerate(text.splitlines(), 1):
        stripped = line.lstrip()
        if stripped.startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        line = re.sub(r"`[^`]*`", "", line)
        for match in re.finditer(r"\[[^\]]*\]\(([^)]+)\)", line):
            target = match.group(1).strip()
            if not target or target.startswith(("http://", "https://", "mailto:", "tel:", "#", "<")):
                continue
            if "<" in target or ">" in target:
                continue
            target = target.split("#", 1)[0].split("?", 1)[0].strip()
            if not target:
                continue
            path = (md.parent / target).resolve()
            if not path.exists():
                print(f"BROKEN {md.relative_to(root)}:{lineno} -> {target}")
                broken += 1
sys.exit(1 if broken else 0)
PY
  then
    pass "relative Markdown links resolve"
  else
    fail "broken relative Markdown links"
  fi
else
  skip "python3 not found; link checks skipped"
fi

section "live sync"
if [ -f "$HOME/.zcode/AGENTS.md" ] && [ "$ROOT" = "$HOME/.zcode/global-instruction" ]; then
  if command -v python3 >/dev/null 2>&1; then
    if python3 - "$ROOT/AGENTS.md" "$HOME/.zcode/AGENTS.md" <<'PY'
import pathlib, sys
pkg = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
live = pathlib.Path(sys.argv[2]).read_text(encoding="utf-8")
prefix = live.split("\n## 12. ", 1)[0].rstrip() + "\n"
sys.exit(0 if prefix == pkg.rstrip() + "\n" else 1)
PY
    then
      pass "live AGENTS.md before '## 12.' matches installed package"
    else
      fail "live AGENTS.md drifted from installed package (rebuild: package AGENTS.md + local '## 12.')"
    fi
  else
    skip "python3 not found; live sync check skipped"
  fi
elif [ "$MERGED" = 1 ]; then
  skip "merged layout has no pristine package copy to compare; install the package to ~/.zcode/global-instruction/ to enable this gate"
else
  skip "live sync check only runs from installed ~/.zcode/global-instruction"
fi

section "quality gate regression"
if [ "$NO_INTEGRATION" = "--no-integration" ]; then
  skip "integration test disabled by --no-integration"
elif command -v just >/dev/null 2>&1 && command -v gitleaks >/dev/null 2>&1; then
  tmp=$(mktemp -d)
  if (
    cd "$tmp"
    git init -q
    git config user.email validator@example.invalid
    git config user.name validator
    cp "$ROOT/templates/quality.just" justfile
    printf 'api_key = "1234567890abcdef1234567890abcdef"\n' >leak.txt
    git add leak.txt
    if just quality >leak.log 2>&1; then
      echo "staged secret was not rejected"
      cat leak.log
      exit 1
    fi
    rm -f leak.txt
    printf 'FOO=bar\n' >.env
    git add -A -f
    if just quality >env.log 2>&1; then
      echo "tracked .env was not rejected"
      cat env.log
      exit 1
    fi
    rm -f .env
    git add -A -f
    if just quality >clean.log 2>&1; then
      exit 0
    fi
    echo "clean repository was rejected"
    cat clean.log
    exit 1
  ); then
    pass "quality gate rejects staged secret/tracked .env and passes clean repo"
  else
    fail "quality gate regression"
  fi
  rm -rf "$tmp"
  tmp=""
else
  skip "just/gitleaks not found; integration check skipped"
fi

section "result"
if [ "$fails" -eq 0 ]; then
  printf 'PASS: %s checks, 0 failures\n' "$checks"
  exit 0
else
  printf 'FAIL: %s checks, %s failure(s)\n' "$checks" "$fails"
  exit 1
fi
