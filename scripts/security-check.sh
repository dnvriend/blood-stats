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

# 4. Run gitleaks if installed
if command -v gitleaks >/dev/null 2>&1; then
    gitleaks detect --no-git --source . --config .gitleaks.toml --redact >/dev/null
    echo "OK: gitleaks clean"
else
    echo "WARN: gitleaks not installed (skipping secret scan)"
fi
