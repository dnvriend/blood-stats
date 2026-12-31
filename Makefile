# BloodStats — Native macOS Menu-Bar System Monitor & Extensible Telemetry Suite
# Built 100% in pure Blood 0.0.28 with Visual Blood & BloodSwiftKit v0.17.0
export PATH := $(HOME)/.blood/bin:$(HOME)/.local/bin:$(HOME)/.local/share/mise/shims:$(PATH)

APP_NAME     := BloodStats
APP_DIR      ?= /Applications
VISUAL_BLOOD ?= /Applications/VisualBlood.app/Contents/MacOS/visual-blood

.DEFAULT_GOAL := help

.PHONY: help doctor check lint quality test security pipeline build dist-verify install run open-ide clean

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

doctor: ## Verify Blood 0.0.28, VisualBlood.app, codesign, and bandage
	@command -v blood >/dev/null || { echo "ERROR: blood not found on PATH"; exit 1; }
	@blood --version | grep -q "0.0.28" || { echo "ERROR: expected blood 0.0.28"; exit 1; }
	@command -v bandage >/dev/null || { echo "ERROR: bandage not found on PATH"; exit 1; }
	@test -x "$(VISUAL_BLOOD)" || { echo "ERROR: VisualBlood.app not found at $(VISUAL_BLOOD)"; exit 1; }
	@blood --version
	@bandage --version

check: ## Typecheck and capability-audit pure-Blood blood_stats_core (caps: [])
	blood check --all-errors --format=compact

lint: ## Soundness, style, and dead-code lints
	blood lint --dead

quality: ## Static architecture, dead-code, duplication & complexity gate (bandage)
	bandage

test: ## Run all blood_stats_core unit tests with overflow/underflow guards
	blood test --guard

security: ## Ban unsafe, ban Swift/Obj-C in pkg/, and run gitleaks
	./scripts/security-check.sh

pipeline: doctor check lint quality test build dist-verify security ## Full fail-fast verification pipeline

build: test ## Compile signed release dist/BloodStats.app via Visual Blood
	"$(VISUAL_BLOOD)" --build-project "$(CURDIR)/app.vbf.json"

dist-verify: ## Verify codesign strictness and zero Homebrew dylibs on dist/BloodStats.app
	codesign --verify --strict "dist/$(APP_NAME).app"
	@BIN="$$(ls dist/$(APP_NAME).app/Contents/MacOS/* | head -n 1)"; \
	test -x "$$BIN" || { echo "FAIL: missing executable in dist/$(APP_NAME).app/Contents/MacOS/"; exit 1; }; \
	if otool -L "$$BIN" | grep -q "/opt/homebrew"; then \
		echo "FAIL: Homebrew dylib dependency detected"; exit 1; \
	fi; \
	echo "OK: dist/$(APP_NAME).app ($$BIN) signed with zero Homebrew dylibs"

install: build dist-verify ## Install signed BloodStats.app to /Applications
	rm -rf "$(APP_DIR)/$(APP_NAME).app"
	cp -R "dist/$(APP_NAME).app" "$(APP_DIR)/$(APP_NAME).app"
	codesign --verify --strict "$(APP_DIR)/$(APP_NAME).app"
	@echo "Installed: $(APP_DIR)/$(APP_NAME).app"

run: install ## Launch BloodStats in the top-right macOS menu bar
	pkill -f "BloodStats.app/Contents/MacOS" 2>/dev/null || true
	open "$(APP_DIR)/$(APP_NAME).app"

open-ide: ## Open app.vbf.json in Visual Blood RAD IDE
	open -a VisualBlood "$(CURDIR)/app.vbf.json"

clean: ## Remove build artifacts
	rm -rf dist build target .blood
