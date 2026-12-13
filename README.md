# Discord Phoenix — 12 Variants

GUI installer for running **12 isolated Discord Phoenix profiles** side by side — each with its own icon color, its own App ID (separate taskbar button), and its own data folder.

![Discord Phoenix 12 Variants](docs/screenshot.png)

## One-line install

```powershell
irm https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/DiscordPhoenix.bat -OutFile "$env:TEMP\DiscordPhoenix.bat"; & "$env:TEMP\DiscordPhoenix.bat"
```

This downloads the single-file installer (`DiscordPhoenix.bat`, PowerShell inside) and opens
the WPF interface with the 12 Discord cards. You can also just download `DiscordPhoenix.bat`
from the repo root and double-click it — no other files needed.

## Setup EXE

Download and run:

```
https://github.com/phwyverysad/discord-phoenix/releases/download/v.0.0.1/DiscordPhoenixSetup-v2.exe
```

The setup is self-contained (about 36 MB): it bundles the Lumen launcher, the Discord
installer, the official Discord Phoenix base installer, the tray-hidden Sunbird loader, the
WebView2 .NET libraries and the WebView2 bootstrapper. It extracts everything to
`%LOCALAPPDATA%\phwyverysad` and `%LOCALAPPDATA%\PowerShellLauncher\bin`, installs WebView2
only when it is missing, hides its own window and opens the Lumen interface with the 12
Discord cards and the Windows catalog. On a fresh PC the first Discord install prepares the
official Discord Phoenix base automatically (a one-time download); later variants reuse it.
No console window is left behind. The EXE is unsigned, so Windows SmartScreen may warn.

## Release v.0.0.1 — one installer per variant

All base files and a standalone installer for each of the 12 programs are in the
[release](https://github.com/phwyverysad/discord-phoenix/releases/tag/v.0.0.1):

- `DiscordPhoenix-Setup.exe`, `DiscordTitan-Setup.exe`, `DiscordHydra-Setup.exe`,
  `DiscordValkyrie-Setup.exe`, `DiscordAtlas-Setup.exe`, `DiscordGriffin-Setup.exe`,
  `DiscordOrion-Setup.exe`, `DiscordKraken-Setup.exe`, `DiscordGenesis-Setup.exe`,
  `DiscordCerberus-Setup.exe`, `DiscordHelios-Setup.exe`, `DiscordChronos-Setup.exe`
- `windows-x64-setup.exe` (official Discord Phoenix client), `DiscordPhoenixSetup.exe`
  (setup engine), `phoenix.dll` (tray-hidden loader), `phoenix-inject.exe`, `install.ps1`
  and `launcher.ps1`

Each variant setup is self-contained. On a fresh PC the first one prepares the official
Discord Phoenix base automatically (one-time 261 MB download), then installs that variant.
The Lumen sidebar also has a **Download base files** button for fetching the base before
installing any card.

On launch Lumen checks the base and shows a **Download the base first** prompt when it is
missing; the 12 Discord cards stay locked until the base is ready.

The base download uses `aria2c` (16 connections, multiple mirrors, checksum verification)
when it is available, with a normal HTTP fallback. If the base ever has to be prepared while
variants already exist, the installer moves the variants aside first and restores them after,
so the official setup cannot delete them.

## Fast launch

Each variant's shortcut (`Discord Phoenix`, `Discord Titan`, ...) runs a small VBS launcher in
`%LOCALAPPDATA%\phwyverysad\launchers` that starts Discord directly with the variant's own
data folders. The window opens in about 0.4 seconds. The Sunbird plugin runtime is skipped in
this mode; run `launcher-mods.cmd` inside the variant folder to start with Sunbird plugins.
The shortcut target is outside the variant root, so the official base setup cannot delete the
variants through the shared shortcut.

## Base files

- Base client and data: `%LOCALAPPDATA%\DiscordPhoenix`
- Base Sunbird loader: `%LOCALAPPDATA%\Sunbird`
- Downloaded base payload: `%TEMP%\windows-x64-setup.exe` (about 261 MB)
- Downloaded setup engine: `%TEMP%\DiscordPhoenixSetup.exe`
- Installer tools (not the base): `%LOCALAPPDATA%\phwyverysad\discord-phoenix` and `%LOCALAPPDATA%\phwyverysadria2c.exe`
- Installed variants: the install root, by default `%USERPROFILE%\Downloads9F7~1\Phoenix12\<slug>`

Deleting the base means deleting the first two folders; the variants stay runnable because each has its own copy.

## Compatibility

- Windows 10/11 64-bit (Discord itself no longer runs on Windows 7/8; the installer and setup
  check the real OS version and show a clear message on unsupported systems)
- Windows PowerShell 5.1
- Microsoft Edge WebView2 for the Lumen interface (included with current Edge)
- Discord Phoenix + Sunbird for the Discord variant cards; the Windows catalog works without them

## Sunbird tray icon hidden

The installer now ships a custom Sunbird loader (`sunbird/phoenix.dll`) that keeps
Sunbird out of the notification area. DevTools still open with `Ctrl+Shift+X` in
Discord, or from Discord User Settings → Sunbird → Open DevTools.

To refresh the loader on installations that already exist (close Discord first):

```powershell
irm https://raw.githubusercontent.com/phwyverysad/discord-phoenix/main/sunbird/apply.ps1 | iex
```

The loader is downloaded once, copied into the base Sunbird folder and every
`Phoenix12\<slug>\Local\Sunbird` folder, and each `launcher.conf` is written
with `auto_update=false` and `hide_tray=true`. The previous loader is kept as
`phoenix.dll.official`.

## Variants

| # | Name | Color | Hex | App ID |
|---|------|-------|-----|--------|
| 1 | Discord Phoenix | Orange | `#FF7A00` | `com.discord.phoenix001` |
| 2 | Discord Titan | Red | `#FF0000` | `com.discord.phoenix002` |
| 3 | Discord Hydra | Maroon | `#800000` | `com.discord.phoenix003` |
| 4 | Discord Valkyrie | Yellow | `#FFFF00` | `com.discord.phoenix004` |
| 5 | Discord Atlas | Blue | `#0000FF` | `com.discord.phoenix005` |
| 6 | Discord Griffin | Olive | `#808000` | `com.discord.phoenix006` |
| 7 | Discord Orion | Navy | `#000080` | `com.discord.phoenix007` |
| 8 | Discord Kraken | Teal | `#008080` | `com.discord.phoenix008` |
| 9 | Discord Genesis | Lime | `#00FF00` | `com.discord.phoenix009` |
| 10 | Discord Cerberus | Green | `#008000` | `com.discord.phoenix010` |
| 11 | Discord Helios | Aqua | `#00FFFF` | `com.discord.phoenix011` |
| 12 | Discord Chronos | Purple | `#800080` | `com.discord.phoenix012` |

**Phoenix** is the main installation (`%LOCALAPPDATA%\DiscordPhoenix`) and is patched to an orange icon. The other 11 variants are independent copies in the install folder, each with a unique App ID so Windows gives it a separate taskbar button.

## Requirements

- Windows 10/11, Windows PowerShell 5.1
- **Discord Phoenix** installed at `%LOCALAPPDATA%\DiscordPhoenix\app\Discord.exe`
- **Sunbird** installed at `%LOCALAPPDATA%\Sunbird\{sunbird.exe, phoenix.dll}`
- About **700 MB free disk per variant** (11 copies ≈ 7.5 GB)

The installer uses the existing Discord Phoenix + Sunbird installation as its base. It does not download or modify the base app except for the Phoenix orange icon.

## Usage

1. Run the GUI.
2. Choose the variants you want (Phoenix is always the main install).
3. Pick an install folder (default: `Downloads\...\Phoenix12`, otherwise `%LOCALAPPDATA%\Phoenix12`).
4. Click **ติดตั้งที่เลือก / Install selected**.
5. Each variant gets a desktop shortcut and a Start Menu shortcut named `Discord <Name>`.

**Uninstall** stops the selected variant's processes and removes its folder and shortcuts. The main Phoenix install is not removed.

## How it works

For every variant, the installer:

1. Copies the base `DiscordPhoenix\app` folder and `Sunbird` folder into `<root>\<variant>\Local`.
2. Recolors the PNG icon resources inside the copied `Discord.exe` to the variant color.
3. Replaces the App ID string `com.discord.libdiscord` with a unique 22-character ID, so Windows taskbar groups it separately.
4. Writes `launcher.cmd`, which redirects `LOCALAPPDATA`, `APPDATA` and `LIBDISCORD_DATA_DIR` to that variant's folder.
5. Creates the desktop/Start Menu shortcut with the variant icon.

The C# PE/PNG patcher is compiled at runtime with `Add-Type` (see `src/PatchApp.cs`).

## Security note

Sunbird is frequently detected by Microsoft Defender as `Trojan:Win32/Wacatac.B!ml` (an ML heuristic). The installer **does not** bypass, disable, or exclude anything in Defender. If you trust the source, add the folder as an exclusion yourself before installing; otherwise do not use it.

The variants inherit your existing Discord Phoenix installation and login state. Logging into a variant uses the normal Discord login flow.

## Build

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/build.ps1
```

This merges:

- `src/Installer.template.ps1` — GUI + engine
- `src/variants.json` — 12 names, colors, App IDs
- `src/lang.json` — Thai/English UI strings
- `src/PatchApp.cs` — icon/App ID patcher
- `assets/icons/*.png` — colored icons (embedded as base64)

into the single-file `install.ps1`.

`tools/make_icons.py` regenerates the 12 icon PNGs from `assets/base-icon.png`.

## Repository layout

```
install.ps1              generated single-file GUI installer
src/                     template, variants, language, C# patcher
assets/                  base icon + 12 colored icons
tools/                   build + icon generation scripts
docs/                    screenshot / notes
legacy/                  development scripts from the first manual setup
reference/install.ps1    GUI reference used as the starting point
```

## Credits

GUI structure adapted from the `FakeMuteDeafen` installer (`reference/install.ps1`). Discord Phoenix and Sunbird belong to their respective authors. This repository only contains installer tooling.
