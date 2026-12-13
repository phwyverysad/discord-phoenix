# Single-File Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship `Setup-DiscordPhoenix.ps1` at repo root — one standalone file that downloads, extracts, and installs the Discord Phoenix base + 12 variants with a GUI.

**Architecture:** Emit the proven template engine (`src/Installer.template.ps1` + `PatchApp.cs` + `Launcher.cs` + icons/locators) as a standalone file via the same substitutions `tools/build.ps1` performs, then add a payload-manifest download/extract layer (`Get-PayloadFile`, `Expand-PayloadFile`) and route the small assets through it, leaving base-install/variant logic untouched.

**Tech Stack:** Windows PowerShell 5.1, WPF (PresentationFramework), .NET Framework `Add-Type`, robocopy, aria2c/BITS fallbacks, GitHub Release `v.0.0.1`.

**Spec:** `docs/superpowers/specs/2026-12-13-single-file-setup-design.md`

## Global Constraints

- Output file: `Setup-DiscordPhoenix.ps1` at repo root; `install.ps1`, `tools/build.ps1`, `src/` untouched.
- Release pinned: `https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/…`; hashes/sizes copied verbatim from the template.
- Windows 10/11 64-bit + PowerShell 5.1 minimums kept (existing preflight).
- Thai strings remain base64 via `T()` (PS 5.1 encoding safety).
- Default root: existing `Get-DefaultRoot` (`Downloads\71F7~1\Phoenix12` else `%LOCALAPPDATA%\Phoenix12`).

## Review Focus

- Corrupt/wrong-size cached payload in `%TEMP%` → SHA256 check must reject and re-download, never install.
- Zip-slip / path escape in `Expand-PayloadFile` Zip kind → destination must stay under chosen root.
- Base already present (or restorable from a variant) → must not re-download 261 MB or delete variants.
- GUI runspace threading → new engine functions must live inside `$EngineBlock` (runs in the MTA runspace), not outer scope.
- PS 5.1 only: no `Expand-Archive -Force` assumptions beyond 5.1, no ternary/null-coalescing operators.

---

### Task 1: Emit standalone file from template

**Files:**
- Create: `Setup-DiscordPhoenix.ps1` (generated, ~same size as `install.ps1`)

**Interfaces:**
- Consumes: `src/Installer.template.ps1`, `src/PatchApp.cs`, `src/variants.json`, `src/lang.json`, `assets/icons/*.png`, `src/Launcher.cs`→`PhoenixLaunch.exe`, `src/base-icons.bin`, `src/base-crash-icons.bin`, `src/locators.seed.json` (same inputs as `tools/build.ps1`).
- Produces: standalone script whose behaviour matches current `install.ps1` before Task 2 edits.

- [ ] **Step 1: Build to the new name** — copy `tools/build.ps1` logic with `$dest = Join-Path $root 'Setup-DiscordPhoenix.ps1'` (run as a one-off shell snippet; do not modify `tools/build.ps1`).
- [ ] **Step 2: Parse check** — `[Parser]::ParseFile` on the output; expect 0 errors.
- [ ] **Step 3: Baseline diff** — `git diff --no-index install.ps1 Setup-DiscordPhoenix.ps1` is empty (identical emit).

### Task 2: Payload manifest + download/extract layer

**Files:**
- Modify: `Setup-DiscordPhoenix.ps1` — inside `$EngineBlock`, after `Add-ELog`:
  - `$PayloadManifest` rows (Name, Urls, Sha256, Size, Kind, Cache): `aria2c.exe` (5649408, Binary), `DiscordPhoenixSetup.exe` (4182456, SetupExe), `windows-x64-setup.exe` (273799449, SetupExe, 2 mirrors), `phoenix.dll` (30273536, Binary, 2 mirrors), `phoenix-inject.exe` (Binary), `amd_ags_x64.dll` (Binary). Hashes: same literals as template.
  - `Get-PayloadFile([string]$Name)` → returns local path: cache+hash hit returns; else aria2 (`Invoke-AriaDownload`) → `Invoke-WebRequest` per mirror; hash mismatch deletes file; throws when all mirrors fail. The 261 MB row additionally tries BITS (existing fallback in `Ensure-Base` stays reachable).
  - `Expand-PayloadFile([string]$Name, [string]$Destination, [string]$AllowedRoot)` → `Zip`: `Expand-Archive` after verifying resolved destination is under `$AllowedRoot`; `Gzip`: `GZipStream` copy; `Binary`: `Copy-Item`; `SetupExe`: no-op return (base flow owns silent run), documented in header comment.
- Modify: route `Ensure-Aria2`, `Ensure-Sunbird`, `Ensure-Ags`, `Get-CustomLoader`, and the `DiscordPhoenixSetup.exe` download in `Ensure-Base` through `Get-PayloadFile` + `Expand-PayloadFile` (Binary kind). Keep logging strings/behaviour otherwise identical.
- Add header comment block at file top: purpose, usage (`powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-DiscordPhoenix.ps1`), flow download→extract→install, hidden test switches.

- [ ] **Step 1: Failing check** — grep for `function Get-PayloadFile` in output → not found before this task.
- [ ] **Step 2: Implement** manifest + both functions + wiring (edits above).
- [ ] **Step 3: Parse check** — 0 errors; `git diff --no-index install.ps1 Setup-DiscordPhoenix.ps1` shows only header/manifest/wiring hunks.
- [ ] **Step 4: Extract smoke** — extract the two new functions into a temp `.ps1`, run Zip + Gzip cases into `%TEMP%\payload-smoke\…`, assert file contents; assert a `../escape` Zip entry is rejected.

### Task 3: Verification

**Files:**
- Test: `Setup-DiscordPhoenix.ps1` (no new test files shipped)

- [ ] **Step 1:** Parser check (0 errors) + manifest hashes byte-compare against template literals.
- [ ] **Step 2:** GUI smoke — launch file, assert topmost window titled `Discord Phoenix - 12 Variants` appears with 12 cards, close it, exit code clean.
- [ ] **Step 3:** Report to user; run destructive `tests/test-base-install.ps1 -Force` (adapted `$installer` path) only on explicit approval.

## Self-review

- Spec coverage: format/source/scope/UI → Tasks 1–2; manifest+expand → Task 2; verification → Task 3. Non-goals respected (no `src/`/`tools/` changes).
- Review Focus items map to: cache-hash (Task 2 `Get-PayloadFile`), zip-slip (Task 2 Step 4), base-present restore (unchanged `Ensure-Base`), runspace scope (functions inside `$EngineBlock`), PS 5.1 syntax (parse check).
