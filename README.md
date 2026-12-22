# NOVA ISLAND — Windows 11 Dynamic Island

An ultra-lightweight, native Windows 11 floating Dynamic Island application built in C# / WPF with native WinRT and Win32 system integrations.

## Deliverables

- **`dist/NOVA-ISLAND-Setup.exe`** — Self-contained Windows 11 installer (no external dependencies or .NET download required). Creates Desktop shortcut, Start Menu shortcut, optional startup registration, Add/Remove Programs entry, and uninstaller.
- **`dist/NOVA-ISLAND.exe`** — Compiled x64 native Windows executable (~214 KB).
- **`dist/NOVA-ISLAND-Uninstall.exe`** — Clean graphical & silent uninstaller.
- **`dist/nova-island.ico`** — Multi-resolution application icon (16, 32, 48, 64, 128, 256 px).

## Features Implemented

- **Dynamic Island UI & Themes** — Floating pill at top center (draggable, edge-resizable width with `Extra Compact` / `Compact` / `Standard` / `Wide` / `Extra Wide` / `Custom` presets and live slider `310–840 px`, multi-monitor aware, DPI-aware) with **Purple** (`#08080D` / `#0C0B13` / `#8B35F5` default), Obsidian, Pure Black OLED, and Glassmorphism themes, custom accent colors, opacity/corner radius controls, subtle top reflection, and smooth spring/cubic animations.
- **Wide 3-Section Music Player & Compact Clock/Calendar** — Expanded music bar splits into Media Info (artwork with subtle purple accent, title, artist, source badge, purple visualizer), Playback Controls (Prev/Play-Pause/Next, seek bar, elapsed/total time, Volume/App Mixer button, collapsible Lyrics toggle), and optional **Lyrics / Info** panel (real synced/plain lyrics via LRCLIB when available; honest metadata fallback, never fake lyrics). Compact mode supports selectable **Clock & Calendar** (calendar icon, time, AM/PM, day/date, status dot), Music, Visualizer, Timer, Notifications, and Battery & Status.
- **Per-App Volume Control (`Command Center → App Mixer`)** — Native Windows Core Audio COM (`IAudioSessionManager2` + `ISimpleAudioVolume`) individual volume sliders & mute toggles per running audio app (Chrome, Opera GX, Spotify, Discord, VLC, etc.) with zero external dependencies.
- **Advanced Clipboard Manager (`Win + Shift + V`)** — Native event-driven Windows clipboard monitoring (`WM_CLIPBOARDUPDATE`, zero polling) supporting plain text, rich text (RTF), URLs, file paths, and images (with local thumbnails). Includes searchable history, pinned & favorite sections, paste-to-previous-window, re-copy, delete, clear unpinned/all, pause monitoring, auto-clear timer, Windows privacy format compliance (`ExcludeClipboardContentFromMonitorProcessing`, `CanIncludeInClipboardHistory`, `Clipboard Viewer Ignore`), automatic password-manager exclusion list, and best-effort sensitive token filtering. All data stays 100% local in `%LOCALAPPDATA%\NovaIsland`.
- **NOVA Command Center (`Ctrl + Alt + C`)** — Floating Apple/Nothing-inspired OLED control panel with real live **Wi-Fi ON/OFF** (SSID & status), **Bluetooth ON/OFF**, **Airplane Mode** (restores prior radio states and reports restrictions honestly), **Brightness slider** (WMI laptop + DDC/CI external monitor fallback), **Volume slider** (Core Audio default output device name + mute), Night Light, Display, Sound, Power, Focus/DND, Screenshot, Lock PC, and quick access to Spotlight, Clipboard, 5m Timer, and Calculator.
- **Spotlight Search (`Alt + Space`)** — Fast centre-screen macOS-inspired floating search window with fuzzy + acronym matching, usage-boosted ranking, and natural quick commands (`timer 10m`, `vol 50`, `brightness 70`, `wifi on/off`, `bluetooth on/off`, `airplane mode`, `calc 250*12`, `search AI news`). Indexes installed Start Menu shortcuts, Registry App Paths, and packaged Windows apps (no hardcoded list), searches files & folders via Windows Search OLE DB plus a bounded local cache, evaluates arithmetic/percentages/math functions safely without `eval`, converts physical units and currencies (free `open.er-api.com` rates cached locally for 12h with last-updated timestamp), executes confirmation-gated system actions, and falls back to Google, Bing, or DuckDuckGo web search.
- **Coordinated Island Integration** — Brief Dynamic Island copy preview with quick Open action, smooth fade-back with click-through when Spotlight or Clipboard overlays open, and live hotkey conflict detection in Settings.
- **Global Floating Overlay & Display Over Apps (`Ctrl + Alt + O`)** — Native Win32 Z-order (`HWND_TOPMOST` / `HWND_NOTOPMOST`), `SetWinEventHook` foreground-app tracking, true click-through outside interactive bounds, DPI/monitor clamping, and three modes: **Always On Top**, **Smart Overlay** (shows on activity, fades when idle), and **Focus Mode** (auto-hides in user-selected apps and fullscreen). Supports Primary, Secondary, Active, or Specific monitor placement, draggable Clipboard panel with **Pin Panel** toggle and remembered position, and graceful fullscreen compatibility (never injects code into apps or games).
- **Modes** — Compact idle (clock + battery/network dot), Compact media (album art + live equalizer), Compact timer, Compact multitasking combined (media + timer), temporary Notification/HUD morph, and Expanded interactive hub (`Media`, `Timer`, `System`, `Browser`, `Alerts`).
- **Music Integration (Windows GSMTC)** — Real Windows Global System Media Transport Controls detecting Spotify, Chrome, Edge, Opera, Opera GX, Firefox, VLC, Windows Media Player, and any GSMTC-compatible app. Displays album art, title, artist, source badge, live progress bar with seeking, Play/Pause, Next, Previous, and master volume control.
- **Browser Integration** — Detects running Chrome, Edge, Opera, Opera GX, and Firefox windows, reads active foreground tab title via Windows UI Automation (no history scraping or logging), detects YouTube/browser media playback, and lists recent completed downloads with Open / Reveal in Folder actions.
- **Timer & Stopwatch** — Multiple simultaneous countdown timers, quick presets (1m, 5m, 10m, 15m, 25m), custom `MM:SS` durations, pause/resume/reset/delete, synthesized crystal chime sound on completion, and stopwatch with laps.
- **Windows 11 System Integration** — Event-driven monitoring:
  - Volume & Mute HUD (CoreAudio `IAudioEndpointVolumeCallback`, zero polling)
  - Brightness HUD (`WmiMonitorBrightnessEvent` on supported internal/laptop displays)
  - Battery, Charging, Low-Battery alerts, Sleep/Wake (`WM_POWERBROADCAST` + `GetSystemPowerStatus`)
  - Network Wi-Fi/Ethernet status (`NetworkChange`)
  - Bluetooth radio status (`Windows.Devices.Radios`)
  - USB connect/disconnect alerts (`WM_DEVICECHANGE` + volume/interface notifications)
  - Screenshot alerts (`FileSystemWatcher` on Pictures/OneDrive Screenshots + clipboard snip detection)
  - Download completion alerts (`FileSystemWatcher` on Downloads, ignoring partial temp files)
  - Windows toast notification sync (`UserNotificationListener`, when permitted by Windows)
  - Fullscreen auto-hide & global keyboard shortcuts
- **Settings Panel** — Persistent JSON configuration (`%LOCALAPPDATA%\NovaIsland\settings.json`) with live preview pill, General, Modules, Appearance, Performance, Shortcuts, and About sections.

## Keyboard Shortcuts

- `Ctrl + Space` — Open Spotlight Search & App Launcher
- `Ctrl + Shift + V` — Open Clipboard Manager
- `Ctrl + Shift + N` — Open NOVA Notes
- `Ctrl + Shift + T` — Open NOVA Timer
- `Ctrl + Shift + C` — Open NOVA Command Center
- `Ctrl + Alt + O` — Cycle Overlay Mode (`Always On Top` → `Smart Overlay` → `Focus Mode`)
- `Ctrl + Alt + Space` — Expand / collapse island
- `Ctrl + Alt + M` — Play / Pause media
- `Ctrl + Alt + T` — Start quick 5-minute timer
- `Ctrl + Alt + S` — Open Settings
- `Ctrl + Alt + H` — Hide / show island
- `Ctrl + Alt + Up / Down` — Brightness Up / Down

### Clipboard Manager Overlay
- `Enter` — Paste selected item into previous window
- `Ctrl + F` — Focus search input
- `Ctrl + Shift + P` — Pin / unpin selected item
- `Delete` — Delete selected item
- `Escape` — Close & restore previous window focus

### Spotlight Search Overlay
- `Up / Down` — Navigate results
- `Enter` — Launch, open, copy calculation/conversion, or confirm destructive action
- `Ctrl + Enter` — Search the current query on Google immediately
- `Tab` / `Shift + Tab` — Cycle search categories (`All`, `Apps`, `Files`, `Folders`, `Web`, `Calc`, `Commands`, `Recent`)
- `Ctrl + A` — Select search text
- `Escape` — Cancel confirmation or close & restore previous window focus
- **Web Prefixes:** `g <query>` (Google), `yt <query>` (YouTube), `w <query>` (Wikipedia), `gh <query>` (GitHub)

## Building From Source

Run from PowerShell on Windows 11 (uses built-in .NET Framework 4.8 `csc.exe` and Windows WinRT metadata — zero external SDK downloads needed):

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

## Installer & Uninstaller CLI Flags

- `NOVA-ISLAND-Setup.exe /silent` — Silent install to `%LOCALAPPDATA%\Programs\NovaIsland`
- `NOVA-ISLAND-Uninstall.exe /silent /removedata` — Silent uninstall including saved settings/logs

## Supported Windows API Boundaries & Compatibility Matrix

- **Normal & Maximized Desktop Apps (Chrome, Opera, Opera GX, Edge, Firefox, VS Code, Visual Studio, Explorer, Spotify, VLC, Windows Settings, Office, Discord, Steam):** Supported via `OverlayManager` using `HWND_TOPMOST` + `SWP_NOOWNERZORDER` + real Z-order occlusion detection (`GetWindow(GW_HWNDPREV)`) + `DwmGetWindowAttribute(DWMWA_EXTENDED_FRAME_BOUNDS)`. Maximized windows with `WS_CAPTION` or taskbar-respecting bounds are no longer misclassified as fullscreen.
- **Borderless Fullscreen:** Supported when **Hide During Fullscreen** is turned OFF (Windows permitting). Auto-hides cleanly when turned ON.
- **Exclusive Fullscreen (D3D) / Protected Video (DRM):** Windows prevents standard layered overlays from rendering reliably on top; detected via `SHQueryUserNotificationState` (`QUNS_RUNNING_D3D_FULL_SCREEN`) and handled gracefully via auto-hide fallback.
- **Elevated (Administrator) Apps (e.g., Task Manager Always-on-Top, elevated Visual Studio/terminals):** Restricted by Windows **User Interface Privilege Isolation (UIPI)**. NOVA ISLAND intentionally does not disable UAC, inject DLLs, or self-elevate; **Settings → Overlay → Overlay Diagnostics** detects and reports elevated occluders clearly.
- **Display Brightness:** Windows exposes WMI brightness control primarily for laptop/internal displays; external desktop monitors that do not expose DDC/WMI brightness display a graceful status message.
- **Windows Toast Sync:** `UserNotificationListener` requires Windows to allow notification access for the app; when denied or restricted for unpackaged apps, NOVA ISLAND continues running normally without errors.
- **Browser Tab Titles:** Read passively from the active window title / UI Automation without installing browser extensions or collecting browsing history.
- **USB Device Names:** Uses Win32 `WM_DEVICECHANGE` drive letters and USB interface VID metadata without requiring elevated drivers.
