# Sunbird loader with the tray icon disabled

Custom Windows build of the Sunbird loader (`phoenix.dll`) used by the 12
Discord Phoenix variants. The notification-area icon (and its
"Sunbird — Click for DevTools" tooltip) is no longer created. Sunbird itself
keeps running inside Discord, and the DevTools shortcut/settings stay
available.

## Files

- `phoenix.dll` — the loader injected into Discord (x86-64, MSVC, static CRT)
- `phoenix-inject.exe` — the matching launcher
- `SHA256.txt` — checksum of `phoenix.dll`

## Source changes

Built from the Sunbird 0.7.1 source tree with these changes:

- `crates/ui-desktop/src/windows.rs`
  - `start_tray()` still calls `start_window_hook()` (DevTools hotkey), then
    returns before the hidden `SunbirdTrayWindow`/`Shell_NotifyIconW` code.
- `crates/ui-desktop/src/lib.rs`
  - `TrayConfig` gained `show_icon`.
- `crates/runtime-desktop/src/config.rs`
  - `LauncherConfig` gained `hide_tray` (default `true`), parsed from and
    rendered to `launcher.conf`.
- `crates/runtime-desktop/src/lib.rs`
  - passes `show_icon: !config::load().hide_tray`.

## Build

- Rust stable (1.100.1) `x86_64-pc-windows-msvc`
- Visual Studio 2026 C++ tools + LLVM `clang-cl` 23.1.7 (the `sunhook-sys`
  C sources need clang-cl)
- `RUSTFLAGS=-C target-feature=+crt-static`
- `cargo build --release -p phoenix-loader -p phoenix-inject`

## How the installer uses it

`install.ps1` downloads `phoenix.dll` from this directory into
`<root>/.cache/phoenix-custom.dll` (once), then copies it into every variant's
`Local\Sunbird\phoenix.dll` and writes `Local\Sunbird\launcher.conf` with:

```
auto_update=false
hide_tray=true
```

`auto_update=false` stops the launcher from replacing the custom loader.

## Notes

- DevTools: press `Ctrl+Shift+X` in Discord, or open Discord User Settings →
  Sunbird → Open DevTools.
- Discord may still show its own tray icon (`tray_icon_app`) when it is
  minimized to tray; that icon belongs to Discord, not Sunbird.
