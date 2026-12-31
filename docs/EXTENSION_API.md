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
  "config_command": "./poll.sh",
  "config_args": ["--config"],
  "save_config_args": ["--save-config"],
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
      "section": "Display",
      "field_type": "select",
      "default_value": "dual_label",
      "options": ["dual_label|Dual Label", "dot|Status Dot", "symbol|SF Symbol", "sparkline|Sparkline"],
      "description": "Choose how this extension renders in the macOS menu bar"
    },
    {
      "key": "warn_load",
      "label": "Load Warning Threshold",
      "section": "Thresholds",
      "field_type": "number",
      "default_value": "4.0",
      "options": [],
      "description": "Highlight amber/red when 1-minute load exceeds this value"
    },
    {
      "key": "show_users",
      "label": "Include Logged-In Users",
      "section": "Display",
      "field_type": "bool",
      "default_value": "true",
      "options": [],
      "description": "Display logged-in user count inside the popover card"
    },
    {
      "key": "alarms_enabled",
      "label": "Enable Alarms",
      "section": "Alarms",
      "field_type": "bool",
      "default_value": "true",
      "options": [],
      "description": "Master switch for alerts emitted by this extension"
    },
    {
      "key": "alarm_categories",
      "label": "Alarm Categories",
      "section": "Alarms",
      "field_type": "multi_select",
      "default_value": "high_load",
      "options": ["high_load|High 1m Load Average"],
      "description": "Select which alert categories are enabled"
    },
    {
      "key": "alarm_popup",
      "label": "Floating Popup on Alarm",
      "section": "Alarms",
      "field_type": "bool",
      "default_value": "false",
      "options": [],
      "description": "Show a floating modal dialog in addition to Notification Center banners"
    },
    {
      "key": "alarm_sound",
      "label": "Alarm Sound",
      "section": "Alarms",
      "field_type": "select",
      "default_value": "Sosumi",
      "options": [
        "Sosumi|Sosumi",
        "Basso|Basso",
        "Glass|Glass",
        "Ping|Ping",
        "Funk|Funk",
        "Submarine|Submarine",
        "silent|Disabled (Silent)"
      ],
      "description": "Audio chime when an alarm fires (choose Disabled (Silent) to mute)"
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
| `config_command` | `string` | No | `""` | Executable invoked for dynamic config discovery / save callbacks (defaults to `command` when blank). |
| `config_args` | `string[]` | No | `[]` | Optional arguments invoked asynchronously off-thread when the user opens the Plugin Config GUI or clicks **Rescan**, emitting `ExtConfigDiscoveryOutput` JSON on stdout. |
| `save_config_args` | `string[]` | No | `[]` | Optional arguments invoked asynchronously off-thread on **Save & Apply** (with `BLOODSTATS_CONFIG_JSON`), emitting `ExtConfigSaveOutput` JSON on stdout so the plugin can persist selections to its own native config file. |
| `popover_width` | `int` | No | `440` | Popover width in points (minimum `260`). |
| `popover_height` | `int` | No | `560` | Popover height in points (minimum `200`). |
| `widget_defaults` | `object` | No | `{"kind":"symbol",...}` | Default menu-bar `kind`, SF `symbol`, and `allow_style_override`. |
| `config_schema` | `array` | No | `[]` | Declarative Settings schema auto-rendered in BloodStats Settings UI. |

---

## 3. Declarative `config_schema` & Dynamic Plugin Config GUI (v0.4.0)

Every built-in and external plugin can be configured inside BloodStats' native floating **Plugin Configuration Window** (`580 × 740`), opened via **Config** on any Vertical Collapse card, **Config…** in any extension popover header, **Configure Plugin…** on right-click, or **Open Plugin Config GUI…** in Extensions Manager.

### 3.1 Supported `ExtConfigField` Properties & `field_type` Controls

| Property | Type | Optional | Description |
|---|---|---|---|
| `key` | `string` | Required | Setting key persisted in `<id>.config.json` and passed inside `BLOODSTATS_CONFIG_JSON`. |
| `label` | `string` | Required | Human-readable label rendered beside the native macOS control. |
| `section` | `string` | Optional (`""`) | Section heading grouping related fields into native rounded cards (blank maps to `"General"`). |
| `field_type` | `string` | Optional (`"text"`) | Control type (see table below). |
| `default_value` | `string` | Optional (`""`) | Default string value used when no saved/discovered value exists or on **Reset Defaults**. |
| `value` | `string` | Optional (`""`) | Current live value populated by dynamic discovery (`config_args`) so checkboxes and inputs pre-populate automatically. |
| `options` | `string[]` | Optional (`[]`) | Choices for `"select"` or `"multi_select"`. Supports both plain `"value"` and `"value\|Display Label"` format! |
| `description` | `string` | Optional (`""`) | Muted explanatory caption rendered beneath the control. |

| `field_type` | Rendered Control | Example Value | Notes |
|---|---|---|---|
| `"bool"` | Native macOS Toggle switch | `"true"` or `"false"` | Saved & passed as `"true"` / `"false"`. |
| `"text"` / `"string"` | Rounded text field | `"https://status.example.com"` | Arbitrary UTF-8 string. |
| `"number"` / `"int"` | Numeric text field | `"4.0"` or `"60"` | Stored as string; parse as float/int in your scraper. |
| `"secret"` | Masked macOS SecureField | `"tok_..."` | Masks characters on screen while editing. |
| `"select"` | Native Pop-up Picker | `"eu-central-1"` | Populated from `options`. Supports `"value\|Display Label"` — shows `Display Label`, saves `value`. |
| `"multi_select"` | Native Checkbox Checklist | `"prod-ro,dev-ro"` | Comma-separated selected option values. Automatically enables the live **Search/Filter** bar, **Selected Only** filter, **Select Shown**, and **Clear** buttons! |

Special convention: if `widget_defaults.allow_style_override` is `true` and your schema defines a `widget_style` field, BloodStats automatically applies the selected style even if your scraper emits a static `widget.kind`.

### 3.2 Dynamic Config Discovery (`config_args`) & Save Callbacks (`save_config_args`)

Plugins whose available options depend on the user's local machine (such as cloud profiles, Kubernetes contexts, local databases, or host lists) can declare `config_args` and `save_config_args` in `manifest.json`:

1. **Discovery (`config_args`)**: When the user opens **Configure: \<Plugin\>** or clicks **Rescan**, BloodStats spawns `config_command` (or `command`) with `config_args` **asynchronously off the UI thread** (passing `BLOODSTATS_ASYNC=1`, `BLOODSTATS_EXT_ID`, `BLOODSTATS_CONFIG_JSON`, `BLOODSTATS_CONFIG_PATH`, and `BLOODSTATS_STATE_DIR`). Your command emits `ExtConfigDiscoveryOutput` JSON on stdout:

```json
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "error": "",
  "title": "Cluster Monitor Configuration",
  "summary": "Scanned 4 cloud profiles & 2 kube contexts from local config",
  "fields": [
    {
      "key": "active_profiles",
      "label": "Active Cloud Profiles",
      "section": "Cloud Profiles",
      "field_type": "multi_select",
      "default_value": "",
      "value": "prod-ro,staging-ro",
      "options": [
        "prod-ro|Production · prod-ro (eu-central-1)",
        "staging-ro|Staging · staging-ro (eu-central-1)",
        "dev-ro|Development · dev-ro (eu-west-1)"
      ],
      "description": "Select which profiles to monitor on each poll cycle"
    },
    {
      "key": "api_token",
      "label": "Optional API Token",
      "section": "Authentication",
      "field_type": "secret",
      "default_value": "",
      "value": "",
      "options": [],
      "description": "Masked token field"
    }
  ]
}
```

2. **Save Callback (`save_config_args`)**: When the user clicks **Save & Apply**, BloodStats atomically persists `<id>.config.json` and — if `save_config_args` is non-empty — spawns `config_command` (or `command`) with `save_config_args` **asynchronously off the UI thread**, passing the newly saved JSON object in `BLOODSTATS_CONFIG_JSON`. Your command persists settings to its own native config (if any) and emits `ExtConfigSaveOutput` JSON on stdout:

```json
{
  "api_version": "bloodstats.extension.v1",
  "ok": true,
  "message": "Saved 2 active profiles & 1 cluster",
  "error": ""
}
```

As soon as `save_config_args` returns `"ok": true`, BloodStats displays `message` in the Config window and immediately triggers a fresh asynchronous `extension-poll` so the menu bar and dropdown reflect the changes right away.

> Built-in **CloudLens Stats** automatically scans `~/.aws/config` locally when opening its Plugin Config GUI, upgrading `aws_profile` to a clickable dropdown populated with every discovered AWS profile.

### 3.3 Per-Metric Alarms, Categories & Silent Audio Convention (v0.5.0)

Every built-in hardware module (`cpu`, `gpu`, `ram`, `disk`, `net`, `battery`, `sensors`, `bluetooth`, `clock`) and every built-in plugin (`cloudlens`, `plasma`, `newsfeed`, `smtp_email`) follows one canonical **`"Alarms"`** section convention in the floating native macOS Config GUI. Third-party extensions are strongly encouraged to adopt the exact same field keys so users get a consistent, predictable alerting experience across every tile:

| Field Key | `field_type` | Default | Purpose |
|---|---|---|---|
| `alarms_enabled` | `"bool"` | `"true"` | Master per-plugin alarm switch. When `"false"`, emit `"alerts": []` (silence every category). |
| `alarm_categories` | `"multi_select"` | `"<cat1>,<cat2>"` | Comma-separated enabled alert categories using `"slug\|Display Label"` options. BloodStats auto-renders native checkboxes with search/filter, **Selected Only**, **Select Shown**, and **Clear**. |
| `<metric>_alarm_threshold` (or `<metric>_warn_*`) | `"number"` | metric-specific | Numeric threshold with exact unit in `label` (e.g. `"Critical Findings Threshold"`, `"GPU VRAM Threshold (%)"`, `"TLS Cert EOL Threshold (days)"`, `"Unread Mail Threshold"`). |
| `alarm_popup` | `"bool"` | `"false"` | Whether triggered alerts should request a floating modal macOS popup (`alert.popup = true`). Defaults to `"false"` so routine alerts deliver quiet Notification Center banners without stealing window focus. |
| `alarm_sound` | `"select"` | `"Sosumi"` / `"Glass"` / `"Ping"` | Per-plugin audio chime. Always include `"silent\|Disabled (Silent)"` in `options`: `["Sosumi\|Sosumi", "Basso\|Basso", "Glass\|Glass", "Ping\|Ping", "Funk\|Funk", "Submarine\|Submarine", "silent\|Disabled (Silent)"]`. Hardware modules also support `"default\|Inherit Global Sound"`. |

#### Host-Side Sound & Popup Dispatch Guarantees

BloodStats enforces strict per-alert sound and popup semantics in its dispatcher (`dispatch_alerts`):

1. **Sound resolution (`resolve_alarm_sound(alert.sound, cfg.alarm_sound)`):**
   - `"silent"` or `"none"` (case-insensitive) ALWAYS resolves to `"silent"` — BloodStats passes `"silent"` to macOS Notification Center and **never** invokes audio playback.
   - `"default"` or `""` inherits the user's global `cfg.alarm_sound` (which itself resolves to `"silent"` if set to `"silent"`, `"none"`, or blank).
   - Any explicit macOS sound name (`"Sosumi"`, `"Basso"`, `"Glass"`, `"Ping"`, `"Funk"`, `"Submarine"`, …) plays at most once per poll batch to avoid overlapping chimes.
2. **Strict opt-in popups (`cfg.alarm_popups && alert.popup`):**
   - A floating modal alert dialog is shown **only** when BOTH the global **Floating macOS alert popups** setting (`cfg.alarm_popups`) AND the individual alert's `popup` flag (`alert.popup`) are `true`.
   - When a popup fires after a notification sound already played — or when the alert's resolved sound is `"silent"` — BloodStats passes `"silent"` to `alert_popup` so sound is never double-played or leaked on silent alerts.
3. **Hardware per-metric alarms (`open_hw_config:<mod_id>`):**
   - Every hardware metric card in Vertical Collapse mode, every hardware detail popover header (`Config…`), right-click menu (`Configure Metric & Alarms…`), and Settings (`Configure Alarms…`) opens the same floating native Config window with `"Display"` (`enabled`, `show_in_bar`, `widget_kind`, `show_title`) and `"Alarms"` (`alarm_enabled`, `alarm_threshold`, `alarm_popup`, `alarm_sound`).
   - Setting `alarm_threshold = 0` uses each metric's smart default: CPU `85%`, GPU `90%`, Memory `88%`, Disk `90%`, Sensors `85°C`, Battery `15%`, Bluetooth accessory `15%`, Network/Clock `0` (off unless set).

---

## 4. Environment Variables Passed to Scrapers & Actions

Whenever BloodStats invokes `command` or `action_command`, it injects these environment variables:

| Variable | Available On | Description |
|---|---|---|
| `BLOODSTATS_ASYNC` | Poll, Action, Config & Save | Always `"1"` on BloodStats v0.2.2+; signals that the process runs off the UI thread with a strict `timeout_ms` wall-clock cap. |
| `BLOODSTATS_EXT_ID` | Poll, Action, Config & Save | The extension `id` from `manifest.json`. |
| `BLOODSTATS_CONFIG_JSON` | Poll, Action, Config & Save | Compact RFC 8259 JSON object of merged `config_schema` defaults + saved overrides (e.g. `{"widget_style":"pie","warn_load":"4.0"}`). |
| `BLOODSTATS_CONFIG_PATH` | Poll, Action, Config & Save | Absolute path to `<extensions_dir>/<id>.config.json`. |
| `BLOODSTATS_STATE_DIR` | Poll, Action, Config & Save | Writable directory `~/.config/blood-stats/state/<id>` for caches/cursors. |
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
| `plasma` | Plasma GPU | Colab GPU runtime (tier/OptiX/VRAM), provisioning quota (`1m`/`4h`/`24h`), and scheduled job queue via `plasma` CLI | `widget_style`, `menubar_stat`, `show_instance`, `pie_donut`, `pie_include_queued`, `alarms_enabled`, `alarm_categories` (`failed_jobs`, `daemon_offline`, `vram_high`), `failed_jobs_threshold`, `vram_alarm_threshold`, `alarm_popup`, `alarm_sound` |
| `newsfeed` | News Feed | Configurable RSS 2.0, Atom XML, or JSON Feed headlines with clickable article actions & new-headline / fetch-error alerts | `feed_url`, `feed_name`, `max_items`, `widget_style`, `alarms_enabled`, `alarm_categories` (`new_items`, `fetch_error`), `alarm_popup`, `alarm_sound` |
| `cloudlens` | CloudLens Stats | Well-Architected cloud posture score, pillar table, findings breakdown, spend & savings via `cloudlens-engine` | `aws_profile`, `region`, `spec_path`, `eval_profile`, `skip_cost`, `auto_scrape`, `widget_style`, `alarms_enabled`, `alarm_categories` (`critical_findings`, `high_findings`, `score_drop`), `critical_alarm_threshold`, `high_alarm_threshold`, `score_alarm_threshold`, `alarm_popup`, `alarm_sound` |
| `smtp_email` | SMTP & Email | Configurable SMTP (`starttls`/`smtps`/`plain`) latency & TLS certificate expiry monitor, MX/SPF/DMARC DNS auth checks, and optional IMAPS unread inbox counter (passwords loaded only at runtime via macOS Keychain or `BLOODSTATS_MAIL_PASS`) | `smtp_host`, `smtp_port`, `tls_mode`, `mail_domain`, `imap_host`, `imap_port`, `username`, `keychain_service`, `widget_style`, `alarms_enabled`, `alarm_categories` (`smtp_down`, `tls_cert_eol`, `dns_auth`, `unread_mail`), `tls_cert_alarm_days`, `unread_alarm_threshold`, `alarm_popup`, `alarm_sound` |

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

Emit items in `alerts` when an actionable threshold is breached (honoring `alarms_enabled`, `alarm_categories`, `alarm_popup`, and `alarm_sound` from `BLOODSTATS_CONFIG_JSON` — see Section 3.3):
- `priority`: `1` (critical / high-priority) or `2` (warning).
- `fingerprint`: stable deduplication key (e.g. `"myext|host|disk_full"`). BloodStats deduplicates repeated alerts across poll ticks with a 300 s cooldown.
- `sound`: macOS system sound name (`"Sosumi"`, `"Basso"`, `"Glass"`, `"Ping"`, `"Funk"`, `"Submarine"`), `"default"` (inherit global), or `"silent"` (strictly mute Notification Center banner, audio playback, and popup).
- `popup`: `true` to request a floating modal popup in addition to a macOS Notification Center banner. BloodStats only shows a modal dialog when **both** global `cfg.alarm_popups` and `alert.popup` are `true`.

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
