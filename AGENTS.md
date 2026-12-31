# AGENTS.md — BloodStats

Open-source (MIT) native macOS menu-bar hardware & extensible system monitor built 100% in pure **Blood `0.0.28`** using **Visual Blood** and **BloodSwiftKit `v0.17.0`**. Inspired by MIT-licensed `exelban/stats`.

## Architecture

- `pkg/core/` (`blood_stats_core`) — **strictly `caps: []`**, zero I/O, zero `unsafe`.
  - `lib.blood` — configuration schema (`BloodStatsConfig`, `ModuleConfig` with per-metric `alarm_enabled`/`alarm_threshold`/`alarm_popup`/`alarm_sound`, `ModuleFlags`, `ClockZone`), `effective_module_alarm_threshold`, `resolve_alarm_sound`, `alarm_sound_options`/`plugin_alarm_sound_options`, `build_hw_metric_config_discovery`/`apply_hw_metric_config_entries`, Full Collapse Mode (`collapse_mode`), independent `enabled` / `show_in_bar` & `hide_in_bar_extensions` helpers, module ordering, secondary widget styles, JSON config codec, and number/rate/size/uptime/UTF-8 formatters.
  - `telemetry.blood` — exact JSON decoder for `blood_swift_kit.sys_telemetry_json()` (`SystemTelemetry`, `TopProcess`, `DiskVolume`, `NetInterfaceItem`, `BluetoothDevice`, `SensorReading`) and pure-Blood world clock formatters.
  - `history.blood` — 30-sample rolling `TelemetryHistory` ring buffers and Swift Charts sparkline series builders.
  - `extension_api.blood` — full **`bloodstats.extension.v1`** manifest/poll/config/dynamic-discovery/save-callback engine (`ExtConfigDiscoveryOutput`, `ExtConfigSaveOutput`, `multi_select_*`, `"value|Label"` option helpers, AWS config profile parser) plus the built-in flagship `plasma` GPU extension.
  - `newsfeed.blood` — pure-Blood RSS 2.0 / Atom XML / JSON Feed built-in `newsfeed` extension.
  - `cloudlens.blood` — pure-Blood CloudLens Well-Architected `metrics.json` built-in `cloudlens` extension.
  - `smtp_email.blood` — pure-Blood SMTP/STARTTLS/SMTPS, TLS certificate expiry, MX/SPF/DMARC DNS auth & optional IMAPS unread built-in `smtp_email` extension.
  - `formatters.blood` — unified `BarSlotSpec` builders for all 9 built-in hardware modules (`cpu`, `gpu`, `ram`, `disk`, `net`, `battery`, `sensors`, `bluetooth`, `clock`), Full Collapse Mode icon/tooltip/metric summary formatters, multi-layer stacking, Combined Mode, and extensions, plus dashboard overview tables and per-metric hardware alarm evaluation (`evaluate_hw_alerts`).
  - `lib_tests.blood` — `blood test --guard` unit test suite with 100% coverage of exported functions.
- `app.vbf.json` — Visual Blood declarative multi-slot menu-bar (`NSStatusItem`) + popover + Settings UI wired to `TStatusBarIcon`, `TMacTelemetry`, `TExtensionHost`, `TTimer`, and `TAlertNotifier`.
- `docs/EXTENSION_API.md` & `examples/extensions/` — third-party developer documentation and starter kits for `bloodstats.extension.v1`.

## Hard Guardrails

1. **Public MIT Repository:** Never commit secrets, credentials, personal tokens, or private employer/internal identifiers anywhere in this repository.
2. **Pure Core (`caps: []`):** Keep `pkg/core` completely free of I/O, `unsafe`, and native Swift/Obj-C files. Any missing macOS native UI or system bridge belongs upstream in `blood-swift-kit` + `visual-blood`.
3. **Zero Dead Code & Clean Quality Gates:** Always run `make check && make lint && make quality && make test && make security` before committing. Every public symbol in `pkg/core` must be covered so `blood lint --dead` reports 0 dead and `bandage` reports 0 errors.
4. **Non-Blocking UI Loop:** Never call synchronous `rad_exec_cli*`, `ext_run_*`, or `ext_open_app` inside `app.vbf.json`. Always dispatch off-thread via `rad_spawn_async*`, `ext_spawn_*_async`, and `ext_open_app_async` (`async_exec_done`).
