# BloodStats

Open-source (**MIT**) native macOS menu-bar hardware monitor and extensible telemetry suite built **100% in pure [Blood](https://github.com/anomalyco/blood) `0.0.28`** using [Visual Blood](https://github.com/dnvriend/visual-blood) and [BloodSwiftKit `v0.17.0`](https://github.com/dnvriend/blood-swift-kit).

Inspired by the MIT-licensed [`exelban/stats`](https://github.com/exelban/stats), BloodStats combines zero-subprocess native macOS & Apple Silicon hardware telemetry with an open, language-agnostic **`bloodstats.extension.v1`** plugin ecosystem — driving **N independent top-right `NSStatusItem` Retina widgets**, a **Combined Mode pill**, or **Full Collapse Mode (one single compact menu-bar icon with a scrollable vertical dropdown & inline drill-in)**, each with rich declarative SwiftUI `NSPopover` dashboards, from one tiny signed native arm64 `.app` bundle.

---

## Highlights (v0.5.0)

- **Per-Metric Hardware Alarms & Floating Config GUI (`open_hw_config:<mod_id>`)**:
  - Click **Config** on any hardware metric card in the Vertical Collapse dropdown, **Config…** in any hardware detail popover header, **Configure Metric & Alarms…** on right-click, or **Configure Alarms…** in Settings to open the native floating macOS Config window (`580 × 740`) for **CPU, GPU, Memory, Disk, Network, Battery, Sensors, Bluetooth, or World Clock**.
  - Independently configure each metric's **Display** (`enabled`, `show_in_bar`, `widget_kind`, `show_title`) and **Alarms** (`alarm_enabled`, `alarm_threshold` with smart defaults — CPU `85%`, GPU `90%`, RAM `88%`, Disk `90%`, Sensors `85°C`, Battery `15%`, Bluetooth accessory `15%`, Network/Clock `0` off — `alarm_popup`, and `alarm_sound` with `default|Inherit Global Sound` and `silent|Disabled (Silent)`).
- **Per-Plugin Alarm Categories (`multi_select`), Thresholds & Silent Mode across ALL Built-In Plugins**:
  - **CloudLens Stats**: `alarms_enabled`, `alarm_categories` (`critical_findings`, `high_findings`, `score_drop`), `critical_alarm_threshold`, `high_alarm_threshold`, `score_alarm_threshold`, `alarm_popup`, `alarm_sound` (with `silent`).
  - **Plasma GPU**: `alarms_enabled`, `alarm_categories` (`failed_jobs`, `daemon_offline`, `vram_high`), `failed_jobs_threshold`, `vram_alarm_threshold`, `alarm_popup`, `alarm_sound` (with `silent`).
  - **News Feed**: `alarms_enabled`, `alarm_categories` (`new_items`, `fetch_error`), `alarm_popup`, `alarm_sound` (default `Glass`, with `silent`).
  - **SMTP & Email**: `alarms_enabled`, `alarm_categories` (`smtp_down`, `tls_cert_eol`, `dns_auth`, `unread_mail`), `tls_cert_alarm_days`, `unread_alarm_threshold`, `alarm_popup`, `alarm_sound` (default `Ping`, with `silent`).
- **Strict Per-Alert `sound` (`silent`) & `popup` Dispatch Enforcement**:
  - Every alert's sound resolves through `resolve_alarm_sound(a.sound, cfg.alarm_sound)` — `"silent"` / `"none"` passes `"silent"` to macOS Notification Center and **never** plays audio.
  - Floating modal popups fire **only** when BOTH global `cfg.alarm_popups` AND per-alert `a.popup` are `true`, keeping quiet banners non-intrusive.
  - Full canonical alarm SDK convention documented in **[docs/EXTENSION_API.md](docs/EXTENSION_API.md)** and demonstrated in [examples/extensions/uptime-demo](examples/extensions/uptime-demo).
- **Dynamic Discovery-Populated Plugin Config GUI (`bloodstats.extension.v1` + `app.extra_panels`)**:
  - Click **Config** on any plugin card in the Vertical Collapse dropdown, **Config…** in any extension popover header, **Configure Plugin…** on right-click, or **Open Plugin Config GUI…** in Extensions Manager to open a dedicated floating native macOS **Plugin Configuration Window (`580 × 740`)**.
  - Supports **section-grouped cards** (`section`), **`multi_select`** native checklists with live **Search/Filter**, **Selected Only**, **Select Shown**, and **Clear**, **`secret`** masked fields, **`select`** pickers with `"value|Display Label"` formatting, **`bool`** switches, and **`text`/`number`** inputs — with a pinned zero-clipping footer (**Reset Defaults**, **Reveal JSON**, **Cancel**, **Save & Apply**).
  - **100% Off-Thread Async Discovery & Save Callbacks**: extensions can declare `config_command` / `config_args` to scan local environments (cloud profiles, Kubernetes contexts, etc.) asynchronously on open/**Rescan**, and `save_config_args` to persist GUI selections back to their own native config files before triggering an immediate live re-poll.
  - Built-in **CloudLens Stats** automatically scans `~/.aws/config` locally and populates its AWS Profile selector as a clickable dropdown.
  - Fixed the macOS GPU popover/dropdown icon to use valid SF Symbol `"display"`.
- **Full Collapse Mode (`collapse_mode`) — Notch-Friendly Single Menu-Bar Icon**:
  - Collapse **all enabled basic hardware stats + all enabled built-in & external extensions** into **one single compact top-right menu-bar icon** (`12%` / `!N` alert indicator / `||` paused), reclaiming horizontal menu-bar space on MacBook Pro notched displays.
  - Clicking the single icon opens a **scrollable vertical dropdown** listing every enabled basic stat (`CPU`, `GPU`, `Memory`, `Network`, `Disk`, `Battery`, `Sensors`, `Bluetooth`, `Clock`) and every enabled plugin/extension with live status badges, summary lines, quick action buttons, and inline **`Details ▸`** drill-in (with a **`← All Stats`** back button and 1-click **`Expand Bar`** / **`Collapse`** switching).
- **Independent Per-Metric Disable (`enabled`) & Menu-Bar GUI Icon Toggle (`show_in_bar`)**:
  - Independently enable/disable **each of the 9 basic stats** (`enabled`) AND independently toggle its top-right menu-bar GUI icon (`show_in_bar`) without losing it in the vertical dropdown or Dashboard — plus one-click **`Hide All Metric Icons`** and **`Show All Enabled Icons`** bulk buttons in Settings.
  - Independently toggle menu-bar GUI icons for **every built-in & external extension** (`hide_in_bar_extensions`) in Extensions Config, with live `[ON · Icon ON]` / `[ON · Icon OFF]` / `[OFF]` badges.
  - **Guaranteed Fallback Access**: even if every hardware module and extension icon is hidden in expanded mode, BloodStats automatically keeps one minimal fallback menu-bar icon open to the vertical dropdown so you never lose access to the app.
  - **Zero-Clipping Popover Layout**: pinned fixed-height action bars and footers keep bottom controls visible across every popover while tables, charts, and logs scroll cleanly inside.
- **Zero-Lag 1 s Native Refresh & 100% Off-Thread Async Extension Engine (`BloodSwiftKit v0.17.1`)**:
  - **0 synchronous blocking calls on the macOS UI loop** — every built-in probe (`plasma`, `newsfeed`, `cloudlens`, `smtp_email`), external extension scraper (`BLOODSTATS_ASYNC=1`), popover action, and app launch executes asynchronously on a concurrent background GCD worker pool with per-extension in-flight deduplication and configurable `timeout_ms`.
  - Background GCD hardware telemetry sampler (`mac_telemetry_json()` reads a pre-encoded snapshot in `<0.05 ms` on the UI thread), lazy per-slot `NSPopover` views, pre-rasterized 2× Retina menu-bar bitmaps, and in-memory config/manifest caching keep steady-state CPU under **~1%** at 1 s refresh.
  - Progressive startup renders the menu bar instantaneously and populates extension widgets smoothly as each background job finishes.
- **100% Pure Blood `0.0.28`**: zero Swift/Obj-C files in the repository, zero `unsafe`, zero Homebrew dylibs, strictly `caps: []` domain core (`pkg/core`).
- **Combined Mode & Multi-Layer Widget Stacking**:
  - Toggle **Combined Menu Bar Mode** to merge all enabled hardware modules and extensions into one compact multi-layer Retina pill, or run each module in its own reorderable `NSStatusItem` slot (`↑ Move Left` / `↓ Move Right`).
  - Stack a **Primary Widget + Secondary Widget** side-by-side inside any module's menu-bar item (e.g. CPU `sparkline` + `bars`, Network `network_arrows` + `dual_label`).
  - **11 Native Retina Widget Styles**: `sparkline`, `dual_sparkline`, `bars`, `pie`, `donut`, `dual_label`, `battery`, `dot`, `symbol`, `tachometer`, and `network_arrows`.
- **9 Deep Apple Silicon & macOS Hardware Modules** (zero subprocesses via BloodSwiftKit v0.17.0 background GCD FFI):
  1. **CPU** — total/user/system/idle utilization, per-core bars or 30-sample sparkline, P/E core counts & frequencies (MHz), IOHID die temperature (°C), IOReport CPU wattage, load averages, and top CPU processes.
  2. **GPU** — Apple Silicon / integrated GPU device, renderer, and tiler utilization, in-use/allocated memory, GPU die temperature & IOReport wattage, and rolling history.
  3. **Memory (RAM)** — active/wired/compressed/cached/free breakdown, memory pressure, swap usage, Retina donut icon, and top memory processes.
  4. **Disk & NVMe SMART** — live read/write throughput, lifetime I/O totals, NVMe SMART health status / wear % / SSD temperature, top disk I/O processes, and mounted internal/external volumes.
  5. **Network, Wi-Fi & Connectivity** — selectable active interface (`Auto` or any discovered interface), live download/upload rates (`network_arrows`, `dual_label`, or `dual_sparkline`), Wi-Fi SSID/RSSI/noise/channel/band/Tx rate, DNS servers, live ping latency chart, and strictly **opt-in** public IP & country lookup.
  6. **Battery & Power** — native battery capsule with charging bolt, charge %, health %, cycle count, adapter wattage, voltage, temperature, Low Power Mode, Optimized Charging, and rolling % history (auto-hides on desktop Macs).
  7. **Sensors, Fans & Apple Silicon Power** — IOHID die temperatures (CPU/GPU/SoC), IOReport power rails (CPU/GPU/ANE/Package watts), thermal state, fan RPMs, and peak temperature chart.
  8. **Bluetooth** — connected Bluetooth HID & audio peripheral battery levels including AirPods Left/Right/Case split batteries (auto-hides when none are connected).
  9. **World Clock** — pure-Blood multi-timezone UTC offset clock with quick Add/Remove timezone controls directly in Settings.
- **4 Built-in Flagship Extensions**:
  1. **`plasma` (Plasma GPU)** — monitors Colab GPU runtimes, OptiX/VRAM, utilization, temperature, provisioning quota windows, and scheduled job queues via `plasma`, with Retina pie/donut/tachometer chart and one-click `Open PlasmaUI`.
  2. **`newsfeed` (News Feed)** — polls any configurable **RSS 2.0, Atom XML, or JSON Feed** URL (defaults to Hacker News frontpage), displays headlines with one-click browser open buttons, manual Refresh, and optional new-headline macOS notifications.
  3. **`cloudlens` (CloudLens Stats)** — displays Well-Architected cloud posture score, grade, pillar breakdown, findings severity donut, coverage, and savings from `cloudlens-engine eval` cached `metrics.json`, with on-demand or scheduled `cloudlens-collector-aws` + `cloudlens-engine` evaluation.
  4. **`smtp_email` (SMTP & Email Checker)** — probes any configurable SMTP relay (`starttls`, `smtps`, or `plain`), measures handshake latency, parses TLS protocol/cipher & certificate expiry days via macOS LibreSSL, verifies domain MX / SPF / DMARC DNS records, and optionally checks IMAPS unread counts using runtime-only macOS Keychain or `BLOODSTATS_MAIL_PASS` credentials (never stored in config files).
- **Open Extension Protocol (`bloodstats.extension.v1`)**:
  - Drop any executable extension (Blood, Bash, Python, Go, Rust, Node, Swift) into `~/.config/blood-stats/extensions/` — no recompilation needed.
  - Auto-rendered native floating **Plugin Config GUI** (`580 × 740`) generated dynamically from each manifest's `config_schema` and optional async `config_args` / `save_config_args` discovery & save callbacks (`bool`, `text`/`string`, `number`/`int`, `secret`, `select`, `multi_select`, `section`, `"value|Display Label"`).
  - Full developer guide and starter kits: **[docs/EXTENSION_API.md](docs/EXTENSION_API.md)**, [examples/extensions/uptime-demo](examples/extensions/uptime-demo), and [examples/extensions/blood-starter](examples/extensions/blood-starter).
- **Native macOS Settings, Pause/Resume & Alerts**:
  - **Pause / Resume Sampling** from the Dashboard, any popover footer, any right-click menu, or Settings.
  - Live **Launch at Login** toggle (`SMAppService.mainApp`), configurable poll interval (`1s`–`10s`), hardware alert thresholds, macOS Notification Center banners, system sounds, and floating popups with cooldown deduplication & 15-minute snooze.

---

## Quick Start

### Prerequisites

- macOS 15.0+ (Apple Silicon arm64)
- **Blood `0.0.28`** on `PATH` (`~/.blood/bin/blood`)
- **`bandage`** on `PATH`
- **Visual Blood** installed at `/Applications/VisualBlood.app` (with `blood-swift-kit v0.17.0`)

### Build, Verify & Install

```bash
# Run full fail-fast verification pipeline (doctor, check, lint, quality, test, build, dist-verify, security)
make pipeline

# Install signed /Applications/BloodStats.app
make install

# Launch in the top-right macOS menu bar
make run
```

### Try an External Extension in 10 Seconds

```bash
mkdir -p ~/.config/blood-stats/extensions
cp -R examples/extensions/uptime-demo ~/.config/blood-stats/extensions/
chmod +x ~/.config/blood-stats/extensions/uptime-demo/poll.sh
```

Then open **Extensions Config…** → **Reload Discovery** in BloodStats to see the live `Uptime & Load Demo` menu-bar widget and its auto-rendered Settings fields.

---

## Architecture

```text
blood-stats/
├── workspace.blood                 # Blood 0.0.28 workspace (pkg/core)
├── Makefile                        # Fail-fast make pipeline & /Applications install
├── app.vbf.json                    # 3-form Visual Blood v0.5.0 app (Per-Metric Alarms + Dynamic Plugin Config GUI + Full Collapse Mode + 100% async UI loop)
├── pkg/core/                       # blood_stats_core (strictly caps: [], zero I/O, zero unsafe)
│   └── src/
│       ├── lib.blood               # Config schema, collapse_mode, independent bar-icon flags, ordering & formatters
│       ├── telemetry.blood         # Deep Apple Silicon & macOS telemetry decoder & world clocks
│       ├── history.blood           # 30-sample rolling ring buffers & Swift Charts points
│       ├── extension_api.blood     # bloodstats.extension.v1 engine + built-in plasma extension
│       ├── newsfeed.blood          # Pure-Blood RSS 2.0 / Atom / JSON Feed built-in extension
│       ├── cloudlens.blood         # Pure-Blood CloudLens Well-Architected built-in extension
│       ├── smtp_email.blood        # Pure-Blood SMTP/TLS/DNS/IMAPS Checker built-in extension
│       ├── formatters.blood        # BarSlotSpec, Full Collapse Mode summaries, multi-layer stacking & Combined Mode
│       └── lib_tests.blood         # blood test --guard unit test suite
├── docs/EXTENSION_API.md           # Third-party bloodstats.extension.v1 specification
├── examples/extensions/            # Copy-pasteable Shell & Blood 0.0.28 starter extensions
└── scripts/security-check.sh       # Zero unsafe, zero Swift/Obj-C, gitleaks check
```

User configuration, cache, and extensions live under `~/.config/blood-stats/`:

```text
~/.config/blood-stats/
├── config.json                     # Global settings, Combined Mode, thresholds & module styles
├── cache/                          # Cached CloudLens evaluation reports
├── state/<ext-id>/                 # Per-extension writable cache directory
└── extensions/
    ├── <ext-id>.json               # Standalone extension manifest
    ├── <ext-id>.config.json        # Auto-managed per-extension settings
    └── <ext-dir>/manifest.json     # Self-contained folder extension
```

---

## License

MIT — see [LICENSE](LICENSE). Inspired by [`exelban/stats`](https://github.com/exelban/stats) (MIT).
