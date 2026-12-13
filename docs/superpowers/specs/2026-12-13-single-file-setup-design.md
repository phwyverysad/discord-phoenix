# Single-File Setup — Design

## Intent (why)
One self-contained PowerShell file a user can copy to a fresh Windows PC (or run via
`irm … | iex` once published) that downloads everything, extracts/installs the base,
and creates the 12 Discord Phoenix variants — with no dependency on this repo's
`src/`, `setup/`, or `single/` folders at runtime.

## Decisions (user-approved 2026-12-13)
- Format: new PowerShell `.ps1` file at repo root: `Setup-DiscordPhoenix.ps1`
  (existing generated `install.ps1` stays untouched).
- Source: GitHub Release `v.0.0.1` of `phwyverysad/discord-phoenix` (existing URLs/hashes).
- Scope: full cycle — preflight → download → extract/install base → Sunbird loader →
  12 variants (own data, icon colour, App ID) → Desktop/Start-Menu shortcuts → uninstall from GUI.
- UI: GUI only by default (WPF cards, TH/EN, root picker, log + progress).
  Hidden switches `-NoGui -PrepareBase -Install/-Uninstall -Root -RemoveBase`
  exist only so the existing automated tests can drive it; no CLI installer UX is added.

## Approach chosen
Reuse the proven engine in `src/Installer.template.ps1` + `src/PatchApp.cs` +
`src/Launcher.cs` (already exercised by `tools/build.ps1` → `install.ps1`), emit it
as the standalone file, then add an explicit payload layer on top:

1. **Payload manifest** (`$PayloadManifest`): one row per release asset —
   `Name, Urls[], Sha256, Size, Kind (Binary|Zip|Gzip|SetupExe), Cache` —
   values copied verbatim from the hashes/sizes already in the template:
   `aria2c.exe` 5,649,408; `DiscordPhoenixSetup.exe` 4,182,456;
   `windows-x64-setup.exe` 273,799,449; `phoenix.dll` 30,273,536;
   `phoenix-inject.exe`; `amd_ags_x64.dll`.
2. **`Get-PayloadFile`** — cache hit → verify SHA256; miss → aria2 (16-conn, existing
   `Invoke-AriaDownload`) → `Invoke-WebRequest`, mirrors in order, BITS for the 261 MB
   client (existing fallback); mismatch → delete + next mirror; throw if all fail.
3. **`Expand-PayloadFile`** — the explicit "แตกไฟล์" step:
   `Zip` → `Expand-Archive` into a guarded destination (must stay under the chosen root);
   `Gzip` → `GZipStream` decompress; `Binary` → copy to destination;
   `SetupExe` → run as the base installer (existing `--payload … --silent` flow in
   `Ensure-Base`, kept as-is because of the exe-hold race it handles).
   Small assets (`aria2c`, Sunbird loader/inject, AGS dll, setup engine) are routed
   through `Get-PayloadFile` + `Expand-PayloadFile`; the 261 MB client keeps its
   aria2→BITS fallback inside `Ensure-Base` via the same manifest row.
4. Everything else unchanged: base restore-from-variant path, icon/AppID patcher
   (`PhoenixPatcher`), native `PhoenixLaunch.exe` (embedded base64), shortcuts,
   `launcher.cmd`/`launcher-mods.cmd`, locators seed, long-path removal.

## Non-goals
- No new payloads, no new release, no repacking a zip asset (Zip/Gzip kinds are
  supported by the layer and smoke-tested, currently unused by the manifest).
- No changes to `install.ps1` generation (`tools/build.ps1` untouched).
- No Defender-exclusion behaviour change (existing background prompt kept).

## Risks / builder calls
- File will be large (icons + launcher embedded base64) — acceptable, same as `install.ps1`.
- PS 5.1 encoding: Thai strings stay base64-encoded via existing `T()` helper.
- Full E2E (261 MB download + install) is destructive to the current base install;
  verify with parser check + GUI smoke + existing `-Force` tests only on explicit go-ahead.

## Verification
1. `[Parser]::ParseFile` — zero errors.
2. Diff vs freshly built `install.ps1` — only header/manifest/wiring hunks differ.
3. GUI smoke: launch, window shows 12 cards, close cleanly.
4. `Expand-PayloadFile` Zip/Gzip smoke on a temp folder (test snippet, not shipped).
5. Existing `tests/test-base-install.ps1 -Force` only if user approves the destructive run.

## Revision (2026-12-13, after review)
The user chose to keep only the real GUI, so the standalone `Setup-DiscordPhoenix.ps1`
was folded into `DiscordPhoenix.GUI.ps1` and the old file deleted:

- Layout: params/encoding/`T` at the top, then the WPF window (cards, search, sidebar,
  session progress, log dialog, TH/EN), then the engine (`$Variants`, `$EngineLang`,
  `$PatcherCs`, `Get-DefaultRoot`, `$EngineBlock`), then the headless dispatch, then the
  window load/show.
- The engine now runs **in-process** in a runspace. The GUI and the engine share one
  synchronized hashtable (`$sync`: `Root, Action, Slugs, Variants, Lang, Logs, Done,
  Error, Progress, Total, PatcherCs, ScriptRoot, …`); a `DispatcherTimer` drains
  `$sync.Logs` into the UI log/status and drives the session bar; cancel calls
  `PowerShell.Stop()`.
- Two engine lines were made runspace-safe: `Add-Type -TypeDefinition $sync.PatcherCs`
  and `$v = $sync.Variants | …`.
- The root picker is visible again in the sidebar (default `Get-DefaultRoot`; `-Root`
  also seeds it); install folder changes rebuild the cards.
- Cards carry `AutomationProperties.AutomationId = card_<slug>` so tests can locate
  them, but selection still needs a real mouse click (Borders have no UIA peer).
- GUI language defaults to EN; the engine gets `$EngineLang[$LangCode]` per run.
- Headless switches (`-NoGui -PrepareBase/-Install/-Uninstall/-RemoveBase -Root
  -SkipDefenderExclusion`) are unchanged and still used by the E2E suite.
- Installed programs are detected automatically: `Test-Installed` now requires the
  variant client (`<root>\<slug>\Local\DiscordPhoenix\app\Discord.exe`), the cards
  show the green tint/bar/`✓ Installed` badge from it, and on open the GUI scans the
  known install folders (`Downloads\71F7~1\Phoenix12`, `%LOCALAPPDATA%\Phoenix12`,
  `Downloads\Phoenix12`) and switches the install folder to whichever holds the most
  variants — unless `-Root`/`PHX_GUI_ROOT` pins one. Regaining focus re-scans and
  rebuilds the grid when the on-disk set changed (installs made outside the GUI).
- `tests/e2e/E2E-Setup.Tests.ps1` was retargeted to this file: real clicks on cards,
  language/search/folder-picker/log-dialog checks, install of all 12, per-variant
  verification + launch, uninstall/reinstall of one variant, close button.
