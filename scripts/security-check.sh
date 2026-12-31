#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# 1. Ban `std.Unsafe` / `unsafe` blocks anywhere in pkg/ or app.vbf.json
TARGETS=("pkg")
if [[ -f "app.vbf.json" ]]; then
    TARGETS+=("app.vbf.json")
fi
if [[ -d "examples" ]]; then
    TARGETS+=("examples")
fi

BAD_UNSAFE="$(grep -rnE '\bstd\.Unsafe\b|\bunsafe\s*\{' "${TARGETS[@]}" 2>/dev/null || true)"
if [[ -n "$BAD_UNSAFE" ]]; then
    echo "FAIL: unsafe usage found:" >&2
    echo "$BAD_UNSAFE" >&2
    exit 1
fi
echo "OK: zero unsafe usage"

# 2. Enforce zero Swift / Objective-C files inside pkg/
NATIVE_FILES="$(find pkg -type f \( -name '*.swift' -o -name '*.m' -o -name '*.mm' \) 2>/dev/null || true)"
if [[ -n "$NATIVE_FILES" ]]; then
    echo "FAIL: Swift/Obj-C files found in pkg/:" >&2
    echo "$NATIVE_FILES" >&2
    exit 1
fi
echo "OK: zero Swift/Obj-C files in pkg/ (100% pure Blood)"

# 3. Ban synchronous/blocking process helpers on the GUI event loop in app.vbf.json
if [[ -f "app.vbf.json" ]]; then
    BAD_SYNC="$(grep -nE 'rad_exec_cli|ext_run_scraper|ext_run_action|ext_open_app\(|std\.sys\.Process' app.vbf.json || true)"
    if [[ -n "$BAD_SYNC" ]]; then
        echo "FAIL: synchronous/blocking CLI or std.sys.Process usage found in app.vbf.json:" >&2
        echo "$BAD_SYNC" >&2
        exit 1
    fi
    echo "OK: zero synchronous/blocking CLI calls in app.vbf.json"
fi

# 4. Run Visual Blood static syntax & UI-loop safety validator if installed
VB_BIN=""
if command -v visual-blood >/dev/null 2>&1; then
    VB_BIN="$(command -v visual-blood)"
elif [[ -x "${HOME}/.local/bin/visual-blood" ]]; then
    VB_BIN="${HOME}/.local/bin/visual-blood"
fi
if [[ -n "$VB_BIN" && -f "app.vbf.json" ]]; then
    VB_OUT="$("$VB_BIN" check app.vbf.json)"
    if ! printf '%s' "$VB_OUT" | grep -qE '"ok"[[:space:]]*:[[:space:]]*true([^a-zA-Z0-9_]|$)' || \
       ! printf '%s' "$VB_OUT" | grep -qE '"errors"[[:space:]]*:[[:space:]]*0([^0-9]|$)' || \
       ! printf '%s' "$VB_OUT" | grep -qE '"warnings"[[:space:]]*:[[:space:]]*0([^0-9]|$)'; then
        echo "FAIL: visual-blood check app.vbf.json reported errors or UI-loop warnings:" >&2
        echo "$VB_OUT" >&2
        exit 1
    fi
    echo "OK: visual-blood check app.vbf.json (0 errors, 0 UI-loop warnings)"
else
    echo "WARN: visual-blood not installed (skipping static UI-loop check)"
fi

# 5. Run gitleaks if installed
if command -v gitleaks >/dev/null 2>&1; then
    gitleaks detect --no-git --source . --config .gitleaks.toml --redact >/dev/null
    echo "OK: gitleaks clean"
else
    echo "WARN: gitleaks not installed (skipping secret scan)"
fi
