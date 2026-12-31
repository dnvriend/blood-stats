#!/usr/bin/env bash
set -euo pipefail

# BloodStats starter extension (`bloodstats.extension.v1`)
# Drop this folder into ~/.config/blood-stats/extensions/uptime-demo/ and reload.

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
WINDOWS="$(read_cfg windows 1m,5m,15m)"

if [[ "${1:-}" == "--config" ]]; then
    CORES="$(sysctl -n hw.ncpu 2>/dev/null || echo 1)"
    HOST="$(scutil --get LocalHostName 2>/dev/null || hostname -s)"
    cat <<EOF
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "error": "",
  "title": "Uptime & Load Demo Configuration",
  "summary": "Detected ${HOST} (${CORES} logical CPU cores)",
  "fields": [
    {
      "key": "windows",
      "label": "Load Windows",
      "section": "Metrics",
      "field_type": "multi_select",
      "default_value": "1m,5m,15m",
      "value": "${WINDOWS}",
      "options": [
        "1m|1-minute average",
        "5m|5-minute average",
        "15m|15-minute average"
      ],
      "description": "Choose which load average intervals to include"
    },
    {
      "key": "warn_load",
      "label": "Load Warning Threshold",
      "section": "Thresholds",
      "field_type": "number",
      "default_value": "4.0",
      "value": "${WARN_LOAD}",
      "options": [],
      "description": "Color turns amber when 1-minute load average exceeds this value"
    },
    {
      "key": "show_users",
      "label": "Show Logged-In Users",
      "section": "Display",
      "field_type": "bool",
      "default_value": "true",
      "value": "${SHOW_USERS}",
      "options": [],
      "description": "Include active user count in the summary card"
    },
    {
      "key": "widget_style",
      "label": "Menu Bar Widget",
      "section": "Display",
      "field_type": "select",
      "default_value": "dual_label",
      "value": "${WIDGET_STYLE}",
      "options": ["dual_label|Dual Label", "dot|Status Dot", "symbol|SF Symbol"],
      "description": "How Uptime & Load appears in the top-right menu bar"
    }
  ]
}
EOF
    exit 0
fi

if [[ "${1:-}" == "--save-config" ]]; then
    cat <<EOF
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "message": "Saved Uptime & Load Demo settings (warn=${WARN_LOAD}, windows=${WINDOWS})",
  "error": ""
}
EOF
    exit 0
fi

if [[ "${BLOODSTATS_ACTION_ID:-}" == "open_activity_monitor" ]] || [[ "${1:-}" == "--action" && "${2:-}" == "open_activity_monitor" ]]; then
    /usr/bin/open -a "Activity Monitor" >/dev/null 2>&1 || true
fi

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
