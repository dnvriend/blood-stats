#!/usr/bin/env bash
set -euo pipefail

# BloodStats starter extension (`bloodstats.extension.v1`)
# Drop this folder into ~/.config/blood-stats/extensions/uptime-demo/ and reload.

if [[ "${BLOODSTATS_ACTION_ID:-}" == "open_activity_monitor" ]] || [[ "${1:-}" == "--action" && "${2:-}" == "open_activity_monitor" ]]; then
    /usr/bin/open -a "Activity Monitor" >/dev/null 2>&1 || true
fi

CFG_JSON="${BLOODSTATS_CONFIG_JSON:-{}}"

read_cfg() {
    local key="$1"
    local fallback="$2"
    local val
    val="$(printf '%s' "$CFG_JSON" | sed -nE "s/.*\"${key}\"[[:space:]]*:[[:space:]]*\"([^\"]*)\".*/\1/p")"
    if [[ -n "$val" ]]; then
        printf '%s' "$val"
    else
        printf '%s' "$fallback"
    fi
}

WIDGET_STYLE="$(read_cfg widget_style dual_label)"
WARN_LOAD="$(read_cfg warn_load 4.0)"
SHOW_USERS="$(read_cfg show_users true)"

CORES="$(sysctl -n hw.ncpu 2>/dev/null || echo 1)"
LOAD_RAW="$(sysctl -n vm.loadavg 2>/dev/null | tr -d '{}' | xargs || echo "0.00 0.00 0.00")"
LOAD_1="$(printf '%s' "$LOAD_RAW" | awk '{print $1}')"
LOAD_5="$(printf '%s' "$LOAD_RAW" | awk '{print $2}')"
LOAD_15="$(printf '%s' "$LOAD_RAW" | awk '{print $3}')"
UP_LINE="$(uptime | sed -E 's/^[[:space:]]+//; s/"/\\"/g')"
USERS_CNT="$(who | wc -l | xargs)"

LOAD_PCT="$(awk -v l="$LOAD_1" -v c="$CORES" 'BEGIN { p = int((l / (c > 0 ? c : 1)) * 100 + 0.5); if (p < 0) p = 0; if (p > 100) p = 100; print p }')"
IS_HIGH="$(awk -v l="$LOAD_1" -v w="$WARN_LOAD" 'BEGIN { print (l >= w) ? 1 : 0 }')"

if [[ "$IS_HIGH" == "1" ]]; then
    COLOR="#F59E0B"
    BADGE="ELEVATED · ${LOAD_1}"
else
    COLOR="#22C55E"
    BADGE="NOMINAL · ${LOAD_1}"
fi

USERS_SUFFIX=""
if [[ "$SHOW_USERS" != "false" ]]; then
    USERS_SUFFIX="\\nActive sessions: ${USERS_CNT}"
fi

cat <<EOF
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "error": "",
  "widget": {
    "kind": "${WIDGET_STYLE}",
    "symbol": "clock.arrow.circlepath",
    "title": "${LOAD_1}",
    "tooltip": "Uptime & Load — 1m ${LOAD_1}, 5m ${LOAD_5}, 15m ${LOAD_15} (${CORES} cores)",
    "top_text": "LOAD",
    "bottom_text": "${LOAD_1}",
    "color": "${COLOR}",
    "color2": "#38BDF8",
    "values": [${LOAD_PCT}],
    "pie_slices": []
  },
  "gui": {
    "title": "Uptime & Load Demo",
    "badge": "${BADGE}",
    "badge_color": "${COLOR}",
    "cards": [
      {
        "title": "System Load",
        "body": "1m: ${LOAD_1} · 5m: ${LOAD_5} · 15m: ${LOAD_15}\\nLogical Cores: ${CORES} · Warn Threshold: ${WARN_LOAD}${USERS_SUFFIX}"
      }
    ],
    "gauges": [
      {
        "label": "Load vs Cores",
        "value": ${LOAD_PCT},
        "text": "${LOAD_1} / ${CORES} cores (${LOAD_PCT}%)"
      }
    ],
    "table": {
      "title": "Load Averages",
      "columns": ["Window", "Average"],
      "rows": [
        ["1 minute", "${LOAD_1}"],
        ["5 minutes", "${LOAD_5}"],
        ["15 minutes", "${LOAD_15}"]
      ]
    },
    "log_text": "${UP_LINE}",
    "actions": [
      {
        "id": "open_activity_monitor",
        "label": "Open Activity Monitor",
        "destructive": false,
        "open_app": "Activity Monitor",
        "open_url": ""
      }
    ]
  },
  "alerts": []
}
EOF
