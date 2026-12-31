# BloodStats Extension API (`bloodstats.extension.v1`)

BloodStats supports an open, language-agnostic extension protocol (`bloodstats.extension.v1`). Any executable — **Blood**, **Shell/Bash**, **Python**, **Go**, **Rust**, **Swift**, or **Node** — can add a custom live widget, native SwiftUI popover dashboard, Settings UI controls, and macOS alerts to the BloodStats menu bar simply by dropping a JSON manifest into `~/.config/blood-stats/extensions/`.

No recompilation of BloodStats is required, and extensions run out-of-process over clean JSON on stdout.

---

## 1. Directory Layout & Discovery

On startup (and whenever you click **Reload Extensions** in Settings), BloodStats scans `~/.config/blood-stats/extensions/` (or your custom `extensions_dir` in `~/.config/blood-stats/config.json`):

```text
~/.config/blood-stats/
├── config.json                             # BloodStats global & hardware module config
├── state/
│   └── <ext-id>/                           # Per-extension writable cache/state directory
└── extensions/
    ├── my-tool.json                        # Pattern A: standalone manifest file
    ├── my-tool.config.json                 # Auto-managed user config (ignored during manifest scan)
    └── uptime-demo/                        # Pattern B: self-contained extension folder
        ├── manifest.json                   # Extension manifest
        └── poll.sh                         # Executable scraper / action handler
```

Discovery rules:
- Both `<dir>/*.json` (excluding `*.config.json`) **and** `<dir>/*/manifest.json` are loaded.
- Relative `command` / `action_command` paths inside a folder extension (e.g., `"./poll.sh"`) resolve relative to the manifest directory; bare command names (e.g., `"my-cli"`) resolve via `PATH` (including `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin`, and `~/.local/share/mise/shims`).
- Saved user settings live in `<dir>/<ext-id>.config.json` and are never overwritten when you update `manifest.json`.

---

## 2. `manifest.json` Schema

```json
{
  "api_version": "bloodstats.extension.v1",
  "id": "uptime-demo",
  "name": "Uptime & Load Demo",
  "version": "0.1.0",
  "author": "your-handle",
  "description": "Live macOS uptime and load average starter extension",
  "enabled": true,
  "poll_interval_s": 10,
  "timeout_ms": 15000,
  "command": "./poll.sh",
  "args": [],
  "action_command": "./poll.sh",
  "action_args": [],
  "popover_width": 400,
  "popover_height": 420,
  "widget_defaults": {
    "kind": "dual_label",
    "symbol": "clock.arrow.circlepath",
    "allow_style_override": true
  },
  "config_schema": [
    {
      "key": "widget_style",
      "label": "Menu Bar Widget",
      "field_type": "select",
      "default_value": "dual_label",
      "options": ["dual_label", "dot", "symbol", "sparkline"],
      "description": "Choose how this extension renders in the macOS menu bar"
    },
    {
      "key": "warn_load",
      "label": "Load Warning Threshold",
      "field_type": "number",
      "default_value": "4.0",
      "options": [],
      "description": "Highlight amber/red when 1-minute load exceeds this value"
    },
    {
      "key": "show_users",
      "label": "Include Logged-In Users",
      "field_type": "bool",
      "default_value": "true",
      "options": [],
      "description": "Display logged-in user count inside the popover card"
    }
  ]
}
```

### Manifest Fields

| Field | Type | Required | Default | Description |
|---|---|---|---|---|
| `api_version` | `string` | Yes | `"bloodstats.extension.v1"` | Must be `"bloodstats.extension.v1"`. |
| `id` | `string` | Yes | — | Unique lowercase slug (`[a-z0-9-_]`). Used as slot ID (`ext_<id>`) and config filename (`<id>.config.json`). |
| `name` | `string` | Yes | — | Human-readable display name shown in Settings and popover header fallback. |
| `version` | `string` | No | `"0.1.0"` | Semver version string. |
| `author` | `string` | No | `""` | Author or organization name. |
| `description` | `string` | No | `""` | Short 1-line summary shown in the Extensions tab. |
| `enabled` | `bool` | No | `true` | Initial enabled state (users can toggle any extension in Settings). |
| `poll_interval_s` | `int` | No | `30` | Polling cadence in seconds (minimum clamped to `5`). |
| `timeout_ms` | `int` | No | `15000` | Maximum wall-clock runtime per background poll/action in milliseconds (clamped to `1000..120000`). |
| `command` | `string` | Yes | — | Executable invoked asynchronously on each poll cycle. |
| `args` | `string[]` | No | `[]` | Arguments passed to `command`. |
| `action_command` | `string` | No | `""` | Executable invoked when the user clicks a custom popover action button. |
| `action_args` | `string[]` | No | `[]` | Base arguments passed to `action_command` before `--action <action_id>`. |
| `popover_width` | `int` | No | `440` | Popover width in points (minimum `260`). |
| `popover_height` | `int` | No | `560` | Popover height in points (minimum `200`). |
| `widget_defaults` | `object` | No | `{"kind":"symbol",...}` | Default menu-bar `kind`, SF `symbol`, and `allow_style_override`. |
| `config_schema` | `array` | No | `[]` | Declarative Settings schema auto-rendered in BloodStats Settings UI. |

---

## 3. Declarative `config_schema` (Auto-Rendered Settings UI)

Every entry in `config_schema` automatically generates a native macOS control inside **BloodStats → Settings → Extensions → Configure**:

| `field_type` | Rendered Control | Example `default_value` | Notes |
|---|---|---|---|
| `"bool"` | Native macOS Toggle switch | `"true"` or `"false"` | Saved & passed as `"true"` / `"false"`. |
| `"text"` / `"string"` | Text field | `"https://status.example.com"` | Arbitrary UTF-8 string. |
| `"number"` / `"int"` | Numeric text field | `"4.0"` or `"60"` | Stored as string; parse as float/int in your scraper. |
| `"select"` | Native Pop-up Picker | `"pie"` | Populated from `options: [...]`. Invalid saved values fall back to `default_value`. |

Special convention: if `widget_defaults.allow_style_override` is `true` and your `config_schema` defines a `widget_style` field, BloodStats automatically applies the selected style even if your scraper emits a static `widget.kind`.

---

## 4. Environment Variables Passed to Scrapers & Actions

Whenever BloodStats invokes `command` or `action_command`, it injects these environment variables:

| Variable | Available On | Description |
|---|---|---|
| `BLOODSTATS_ASYNC` | Poll & Action | Always `"1"` on BloodStats v0.2.2+; signals that the process runs off the UI thread with a strict `timeout_ms` wall-clock cap. |
| `BLOODSTATS_EXT_ID` | Poll & Action | The extension `id` from `manifest.json`. |
| `BLOODSTATS_CONFIG_JSON` | Poll & Action | Compact RFC 8259 JSON object of merged `config_schema` defaults + saved overrides (e.g. `{"widget_style":"pie","warn_load":"4.0"}`). |
| `BLOODSTATS_CONFIG_PATH` | Poll & Action | Absolute path to `<extensions_dir>/<id>.config.json`. |
| `BLOODSTATS_STATE_DIR` | Poll & Action | Writable directory `~/.config/blood-stats/state/<id>` for caches/cursors. |
| `BLOODSTATS_ACTION_ID` | Action only | The clicked `action.id`. BloodStats also appends `--action <action_id>` to `action_args` unless already present. |

---

## 5. Async Execution & Non-Blocking Host Contract

As of **BloodStats v0.2.2** (powered by `BloodSwiftKit v0.17.0`), **every extension scraper, built-in probe, interactive action, and app launch runs strictly asynchronously off the macOS UI event loop**:

- **Zero UI-loop blocking:** Scrapers (`command`) and interactive actions (`action_command`) are spawned on a concurrent background GCD utility worker queue (`ext_spawn_scraper_async` / `ext_spawn_action_async`). Completion wakes the macOS runloop in `<1 ms` via `async_exec_done` (`<exit_code>|<tag>`) — popovers, menus, and 1 s hardware telemetry never stutter or stall, even while slow network or cloud probes are active.
- **Per-extension in-flight deduplication:** Each extension is tracked by deterministic job tags (`ext:<id>:poll`, `ext:<id>:act:<action_id>`). If a scraper is still running when the next `poll_interval_s` tick arrives, BloodStats skips the overlapping spawn and keeps displaying the last cached `ExtPollOutput`.
- **Wall-clock timeout enforcement (`timeout_ms`):** Declare optional `timeout_ms` in `manifest.json` (default `15000`, clamped to `1000..120000`). Processes exceeding their budget are terminated cleanly (`SIGTERM`, followed by `SIGKILL` after 250 ms) and report exit code `-1`.
- **Progressive startup:** On launch, BloodStats renders the menu bar instantaneously from cached telemetry and lightweight loading placeholders, then dispatches all enabled extensions concurrently in the background so each slot populates as soon as its job completes.
- **Environment signaling (`BLOODSTATS_ASYNC=1`):** Every async poll and action receives `BLOODSTATS_ASYNC=1`.
- **Plugin authoring expectations:**
  - Emit a single clean JSON object to stdout and exit promptly (`<2 s` typical, always under `timeout_ms`).
  - Write diagnostics to **stderr**, never stdout.
  - Never block waiting for interactive browser logins or TTY prompts during background polls (reserve interactive flows for explicit user-clicked popover actions).

---

## 6. Poll Output JSON Contract

Your `command` MUST print a single JSON object to **stdout** and exit `0`. (BloodStats skips any non-JSON preamble before the first `{`, though clean stdout is strongly recommended.)

```json
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "error": "",
  "widget": {
    "kind": "pie",
    "symbol": "waveform.path.ecg",
    "title": "4/4 OK",
    "tooltip": "Service Health — 4/4 healthy",
    "top_text": "SVC",
    "bottom_text": "4/4",
    "color": "#22C55E",
    "color2": "#38BDF8",
    "values": [],
    "pie_slices": [
      { "label": "Healthy", "value": 4.0, "color": "#22C55E" }
    ]
  },
  "gui": {
    "title": "Service Health",
    "badge": "HEALTHY (4/4)",
    "badge_color": "#22C55E",
    "cards": [
      { "title": "Summary", "body": "All 4 targets responding within 80 ms." }
    ],
    "gauges": [
      { "label": "Peak CPU", "value": 24, "text": "24%" }
    ],
    "chart": {
      "title": "Latency Trend",
      "style": "area",
      "points": [["0", "18.0", "#38BDF8"], ["1", "22.5", "#38BDF8"]]
    },
    "table": {
      "title": "Targets",
      "columns": ["Name", "Status", "Latency"],
      "rows": [["api-eu", "OK", "19 ms"]]
    },
    "log_text": "Optional scrollable monospace diagnostics...",
    "actions": [
      { "id": "open_dash", "label": "Open Dashboard", "destructive": false, "open_app": "", "open_url": "https://example.com" },
      { "id": "refresh", "label": "Force Re-Check", "destructive": false, "open_app": "", "open_url": "" }
    ]
  },
  "alerts": [
    {
      "priority": 1,
      "fingerprint": "svc|api-eu|down",
      "title": "Target Down: api-eu",
      "subtitle": "HTTP 503",
      "body": "Health probe returned HTTP 503 for 3 consecutive checks.",
      "sound": "Sosumi",
      "popup": true
    }
  ]
}
```

### 6.1 Supported `widget.kind` Values (11 Native Retina Styles)

| `widget.kind` | Required Fields | Optional Fields | Visual Rendering |
|---|---|---|---|
| `"sparkline"` | `values: [f64]` (`0..100`) | `color`, `title` | Retina filled sparkline area graph + optional text title. |
| `"dual_sparkline"` | `values: [f64]` (concatenated `[series1..., series2...]`, len >= 4) | `color`, `color2`, `title` | Two overlaid Retina sparklines (e.g. RX/TX or Read/Write). |
| `"bars"` | `values: [f64]` (`0..100`, up to 20 bars) | `color` (omit for auto blue/amber/red), `title` | Crisp vertical per-core / multi-channel bar meter. |
| `"pie"` | `pie_slices: [{label, value, color}]` | `title` | Filled 18pt Retina pie chart icon. |
| `"donut"` | `pie_slices: [{label, value, color}]` | `title` | Hollow 18pt Retina donut ring icon. |
| `"dual_label"` | `top_text`, `bottom_text` | `color` (top), `color2` (bottom), `title` | Two-line stacked monospaced micro-labels (e.g. `↓ 4.2M` / `↑ 0.8M`). |
| `"battery"` | `values: [pct, charging_flag]` (`pct` `0..100`, `charging_flag` `1.0` or `0.0`) | `color`, `title` | Native battery capsule with fill level & charging bolt. |
| `"dot"` | `color` (hex `#RRGGBB`) | `title` | Crisp glowing status dot + optional text label. |
| `"symbol"` | `symbol` (macOS SF Symbol name) | `title` | Native macOS SF Symbol + optional text label. |
| `"tachometer"` | `values: [pct]` (`0..100`) | `color`, `title` | 20×18pt radial 240° arc gauge with active sweep & needle. |
| `"network_arrows"` | `values: [rx_bps, tx_bps]` | `color` (RX), `color2` (TX), `title` | 22×18pt dual vertical activity arrows (`↓` lit when RX > 512 B/s, `↑` lit when TX > 512 B/s). |

Hardware modules also support multi-layer composite icons (`secondary_widget_kind`) and **Combined Mode** (`widget_kind: "multi"` via `widget_layers`).

### 6.2 Built-in Flagship Extensions

BloodStats ships with four built-in `bloodstats.extension.v1` extensions configured through **Settings → Extensions**:

| ID | Name | Purpose | Key `config_schema` Options |
|---|---|---|---|
| `plasma` | Plasma GPU | Colab GPU runtime (tier/OptiX/VRAM), provisioning quota (`1m`/`4h`/`24h`), and scheduled job queue via `plasma` CLI | `widget_style`, `menubar_stat`, `show_instance`, `pie_donut`, `pie_include_queued` |
| `newsfeed` | News Feed | Configurable RSS 2.0, Atom XML, or JSON Feed headlines with clickable article actions & new-headline notifications | `feed_url`, `feed_name`, `max_items`, `widget_style`, `notify_new` |
| `cloudlens` | CloudLens Stats | Well-Architected cloud posture score, pillar table, findings breakdown, spend & savings via `cloudlens-engine` | `aws_profile`, `region`, `spec_path`, `eval_profile`, `skip_cost`, `auto_scrape`, `widget_style` |
| `smtp_email` | SMTP & Email | Configurable SMTP (`starttls`/`smtps`/`plain`) latency & TLS certificate expiry monitor, MX/SPF/DMARC DNS auth checks, and optional IMAPS unread inbox counter (passwords loaded only at runtime via macOS Keychain or `BLOODSTATS_MAIL_PASS`) | `smtp_host`, `smtp_port`, `tls_mode`, `mail_domain`, `cert_warn_days`, `imap_host`, `imap_port`, `username`, `keychain_service`, `notify_unread`, `widget_style` |

### 6.3 Popover `gui` Blocks

All blocks inside `gui` are optional — omit empty blocks and BloodStats renders only populated sections:
- `cards`: array of `{ "title", "body" }` rounded info cards (supports `\n` multi-line bodies).
- `gauges`: array of `{ "label", "value" (0..100), "text" }` progress gauges.
- `chart`: native Swift Charts view (`style`: `"line"`, `"area"`, `"bar"`, `"pie"`, or `"donut"`; `points`: `[["x_label", "numeric_val", "#RRGGBB"], ...]`).
- `table`: native macOS data table (`title`, `columns`, `rows`).
- `log_text`: syntax/severity-highlighted scrollable monospace log viewer (`⌘F` find, `⌘C` copy).
- `actions`: footer action buttons:
  - If `open_app` is non-empty, BloodStats opens `/usr/bin/open -a <open_app>` directly (no subprocess needed).
  - If `open_url` is non-empty, BloodStats opens the URL in the default browser.
  - Otherwise, BloodStats runs `action_command` with `action_args` + `--action <id>` and `BLOODSTATS_ACTION_ID=<id>`, then triggers an immediate refresh poll!

### 6.4 `alerts`

Emit items in `alerts` when an actionable threshold is breached:
- `priority`: `1` (critical / high-priority) or `2` (warning).
- `fingerprint`: stable deduplication key (e.g. `"myext|host|disk_full"`). BloodStats deduplicates repeated alerts across poll ticks.
- `sound`: macOS system sound name (`"Sosumi"`, `"Basso"`, `"Glass"`, `"Ping"`, `"Funk"`, `"Submarine"`, or `"silent"`).
- `popup`: `true` to raise an attention popup in addition to a macOS notification banner (respecting user Settings).

---

## 7. Quick Start & Debugging

### Try the Included Shell Starter in 10 Seconds

```bash
mkdir -p ~/.config/blood-stats/extensions
cp -R examples/extensions/uptime-demo ~/.config/blood-stats/extensions/
chmod +x ~/.config/blood-stats/extensions/uptime-demo/poll.sh
```

### Test Your Scraper Locally Before Reloading

```bash
BLOODSTATS_EXT_ID="uptime-demo" \
BLOODSTATS_CONFIG_JSON='{"widget_style":"dual_label","warn_load":"4.0","show_users":"true"}' \
~/.config/blood-stats/extensions/uptime-demo/poll.sh | python3 -m json.tool
```

### Common Troubleshooting

1. **Extension doesn't appear in Settings → Extensions**: verify `api_version` is `"bloodstats.extension.v1"`, `id` and `name` are non-empty, `command` is set, and the filename does not end in `.config.json`.
2. **Command works in Terminal but fails inside BloodStats.app**: GUI apps launched from Finder have a minimal `PATH`. Install binaries to `~/.local/bin` or `/opt/homebrew/bin`, or use a relative `./script.sh` path inside a folder extension.
3. **Malformed JSON / stderr noise**: write debug diagnostics to **stderr** (`>&2`), never stdout, so stdout remains a single clean JSON object.
