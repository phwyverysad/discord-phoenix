# Modified Sunbird source

These four files are the complete set of source changes used to build
`../phoenix.dll` (Sunbird 0.7.1, Windows x86-64).

| File | Change |
|---|---|
| `crates/ui-desktop/src/windows.rs` | `start_tray()` still starts the DevTools window hook, then returns before creating `SunbirdTrayWindow`/the notification icon |
| `crates/ui-desktop/src/lib.rs` | `TrayConfig` gains `show_icon` |
| `crates/runtime-desktop/src/config.rs` | `LauncherConfig` gains `hide_tray` (default `true`), parsed/rendered in `launcher.conf` |
| `crates/runtime-desktop/src/lib.rs` | passes `show_icon: !config::load().hide_tray` |

Copy them over the matching paths in a Sunbird 0.7.1 checkout and build with
the instructions in `../README.md`.
