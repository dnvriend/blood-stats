# BloodStats

Open-source (**MIT**) native macOS menu-bar hardware monitor and extensible telemetry suite built **100% in pure [Blood](https://github.com/anomalyco/blood) `0.0.28`** using [Visual Blood](https://github.com/dnvriend/visual-blood) and [BloodSwiftKit `v0.15.0`](https://github.com/dnvriend/blood-swift-kit).

Inspired by the MIT-licensed [`exelban/stats`](https://github.com/exelban/stats), BloodStats combines zero-subprocess native macOS hardware monitoring with an open, language-agnostic **`bloodstats.extension.v1`** plugin ecosystem — driving **N independent macOS top-right `NSStatusItem` Retina widgets + rich SwiftUI popovers** from one tiny native arm64 `.app` bundle.

---

## Highlights

- **100% Pure Blood `0.0.28`**: zero Swift/Obj-C files in the repository, zero `unsafe`, zero Homebrew dylibs, strictly `caps: []` domain core (`pkg/core`).
- **Multi-Slot Native macOS Menu Bar**: every enabled hardware module and extension renders its own independent top-right `NSStatusItem` with 9 Retina widget styles (`sparkline`, `dual_sparkline`, `bars`, `pie`, `donut`, `dual_label`, `battery`, `dot`, `symbol`) and bespoke declarative SwiftUI `NSPopover` dashboards.
- **9 Built-in Hardware Modules** (sampled natively via BloodSwiftKit FFI with zero subprocesses):
  1. **CPU** — total/user/system/idle utilization, per-core bars or 30-sample sparkline, P/E core counts, load averages, and top CPU processes.
  2. **GPU** — Apple Silicon / integrated GPU device, renderer, and tiler utilization, in-use/allocated memory, and rolling sparkline history.
  3. **Memory (RAM)** — active/wired/compressed/cached/free breakdown, memory pressure, swap usage, Retina donut icon, and top memory processes.
  4. **Disk** — live read/write throughput, lifetime I/O totals, normalized activity chart, and mounted internal/external volumes table.
  5. **Network** — active interface & local IPv4, live download/upload rates (`dual_label` or `dual_sparkline`), and session totals.
  6. **Battery** — native battery capsule with charging bolt, charge %, health %, cycle count, wattage, voltage, temperature, and time remaining (auto-hides on desktop Macs).
  7. **Sensors & Fans** — thermal state, peak temperature, full hardware sensor table, and fan RPMs.
  8. **Bluetooth** — connected Bluetooth HID peripheral battery levels (auto-hides when no battery-reporting peripherals are connected).
  9. **World Clock** — pure-Blood multi-timezone UTC offset clock (`UTC`, `AMS`, `NYC`, `TYO`, configurable in `config.json`).
- **Built-in Flagship Extension: `plasma` (GPU Runtime & Job Queue)**:
  - Monitors Colab GPU runtimes, VRAM, utilization, temperature, quota windows, and scheduled jobs via the `plasma` CLI, with Retina pie/donut menu-bar chart, live gauges, job table, and one-click `Open PlasmaUI`.
- **Open Extension Protocol (`bloodstats.extension.v1`)**:
  - Drop any executable extension (Blood, Bash, Python, Go, Rust, Node, Swift) into `~/.config/blood-stats/extensions/` — no recompilation needed!
  - Auto-rendered **Extensions Config** UI generated dynamically from each manifest's `config_schema` (`bool`, `text`, `number`, `select`).
  - Full developer guide and starter kits: **[docs/EXTENSION_API.md](docs/EXTENSION_API.md)**, [examples/extensions/uptime-demo](examples/extensions/uptime-demo), and [examples/extensions/blood-starter](examples/extensions/blood-starter).
- **Native macOS Settings & Alerts**:
  - Live **Launch at Login** toggle (`SMAppService.mainApp`), configurable poll interval (`1s`–`10s`), per-module widget style & visibility, hardware threshold alerts, Notification Center banners, system sounds, and floating popups with cooldown deduplication & 15-minute snooze.

---

## Quick Start

### Prerequisites

- macOS 15.0+ (Apple Silicon arm64)
- **Blood `0.0.28`** on `PATH` (`~/.blood/bin/blood`)
- **`bandage`** on `PATH`
- **Visual Blood** installed at `/Applications/VisualBlood.app` (with `blood-swift-kit v0.15.0`)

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
├── app.vbf.json                    # 3-form Visual Blood app (Dashboard, Settings, Extensions)
├── pkg/core/                       # blood_stats_core (strictly caps: [], zero I/O, zero unsafe)
│   └── src/
│       ├── lib.blood               # Config schema, JSON codec, formatters
│       ├── telemetry.blood         # 61-field native macOS telemetry decoder & world clocks
│       ├── history.blood           # 30-sample rolling ring buffers & Swift Charts points
│       ├── extension_api.blood     # bloodstats.extension.v1 engine + built-in plasma extension
│       ├── formatters.blood        # BarSlotSpec builders for all 9 HW modules & extensions
│       └── lib_tests.blood         # blood test --guard unit test suite
├── docs/EXTENSION_API.md           # Third-party bloodstats.extension.v1 specification
├── examples/extensions/            # Copy-pasteable Shell & Blood 0.0.28 starter extensions
└── scripts/security-check.sh       # Zero unsafe, zero Swift/Obj-C, gitleaks check
```

User configuration and extensions live under `~/.config/blood-stats/`:

```text
~/.config/blood-stats/
├── config.json                     # Global settings, alert thresholds & module styles
├── state/<ext-id>/                 # Per-extension writable cache directory
└── extensions/
    ├── <ext-id>.json               # Standalone extension manifest
    ├── <ext-id>.config.json        # Auto-managed per-extension settings
    └── <ext-dir>/manifest.json     # Self-contained folder extension
```

---

## License

MIT — see [LICENSE](LICENSE). Inspired by [`exelban/stats`](https://github.com/exelban/stats) (MIT).
