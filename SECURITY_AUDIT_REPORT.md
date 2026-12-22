# NOVA ISLAND — Security Audit Report

**Audit Date:** 2026-12-22
**Project Path:** `C:\Users\EHSAN\AppData\Local\agy\bin\nova-island`
**Application Type:** Native Windows 11 C# / WPF desktop application (.NET Framework 4.8, zero NuGet/npm packages, no HTML/CSS/JS frontend)
**Scope:** Full source code audit, remediation, repository security preparation, rebuild, and automated non-destructive security testing.

> **Disclaimer:** No software can be claimed 100% secure. This report reflects issues identified and verified in the current local source snapshot and documents remaining risks and untested items honestly.

---

## Executive Summary

- **0 Critical**, **3 High**, **5 Medium**, **4 Low**, and **2 Informational** findings were recorded.
- **All confirmed code vulnerabilities** across Critical/High/Medium/Low categories were fixed and compiled cleanly with zero errors via `build.ps1`.
- **89 / 89** automated non-destructive unit/security verification checks passed against the rebuilt `dist/NOVA-ISLAND.exe`.
- **Zero hardcoded secrets, API keys, credentials, or personal information** were found in source files. No `.env.example` was created because the application uses no API keys or environment variables.

---

## Files Inspected (100% Source Coverage)

- **Build & Docs:** `build.ps1`, `README.md`, `src/AssemblyInfo.cs`, `src/Program.cs`
- **Installer (4):** `installer/InstallerAssemblyInfo.cs`, `installer/SetupApp.cs`, `installer/UninstallApp.cs`, `installer/UninstallerAssemblyInfo.cs`
- **Core (7 + 1 added):** `src/Core/EventBus.cs`, `src/Core/Logger.cs`, `src/Core/Models.cs`, `src/Core/SingleInstance.cs`, `src/Core/StartupHelper.cs`, `src/Core/Win32Interop.cs`, `src/Core/WinRtHelper.cs`, *(new)* `src/Core/SecurityHelpers.cs`
- **Modules (15):** `BrowserManager.cs`, `ClipboardManager.cs`, `ExpressionEvaluator.cs`, `LyricsService.cs`, `MediaManager.cs`, `NotificationManager.cs`, `OverlayManager.cs`, `PerAppAudio.cs`, `ScreenCaptureService.cs`, `SettingsManager.cs`, `SpotlightService.cs`, `SystemMonitor.cs`, `TimerManager.cs`, `UnitConverter.cs`, `WifiService.cs`
- **UI (11):** `AnimationEngine.cs`, `ClipboardWindow.cs`, `CommandCenterWindow.cs`, `IconGenerator.cs`, `IslandWindow.cs`, `NotesWindow.cs`, `RegionSelectWindow.cs`, `SettingsWindow.cs`, `SpotlightWindow.cs`, `ThemeAndIcons.cs`, `WorkspaceWindow.cs`

---

## Findings & Remediation

### High Severity

#### H-1: Command Injection & Unbounded Directory Deletion in Uninstaller
- **File:** `installer/UninstallApp.cs`
- **Issue:** Built `cmd.exe` arguments by concatenating `installDir` into `rmdir /S /Q "<installDir>"`. A path containing shell metacharacters (`"`, `&`, `|`, `^`, `%`) enabled command injection, and running the uninstaller from an unexpected folder risked recursively deleting unrelated files.
- **Why It Matters:** Arbitrary command execution and destructive data loss on uninstall.
- **Fix:** Added `IsSafeNovaInstallDir()` (requires `%LOCALAPPDATA%\Programs\NovaIsland` or a folder strictly named `NovaIsland` matching `InstallLocation`, never a drive root), `HasCmdMetaChars()` check, full `System32\cmd.exe /D /C` path, exact-file deletion only (`NOVA-ISLAND.exe`, `nova-island.ico`, `NOVA-ISLAND-Uninstall.exe`), and non-recursive `rmdir`. Scoped `NOVA-ISLAND` process termination to the matching install directory.
- **Verification:** Rebuilt `NOVA-ISLAND-Uninstall.exe`; `SecurityHelpers.ContainsCmdMetaChars` passed 5/5 tests. End-to-end execution of the uninstaller against a real install was **not** performed (non-destructive rule).

#### H-2: Unvalidated URI / Protocol Launching
- **Files:** `src/Modules/SpotlightService.cs`, `src/Modules/SystemMonitor.cs`, `src/UI/CommandCenterWindow.cs`, `src/UI/WorkspaceWindow.cs`, `src/UI/SettingsWindow.cs`
- **Issue:** `StartUri`, `OpenExternalUrl`, and `OpenUri` passed raw strings straight to `Process.Start(new ProcessStartInfo(uri) { UseShellExecute = true })` with no scheme restriction. Direct URL detection also permitted unencrypted `http://`.
- **Why It Matters:** Could launch dangerous protocol handlers (`javascript:`, `vbscript:`, `data:`, `file:`, `ms-msdt:`) or downgrade web traffic to plaintext HTTP.
- **Fix:** Centralized all URI launches through `SecurityHelpers.TryOpenSafeUrl()`, which restricts URLs strictly to `https://` (no embedded `user:pass@`, no control characters, max 2048 chars) and allowlisted Windows Settings URIs (`ms-settings:[a-z0-9-]*`, exact `ms-availablenetworks:`). `http://` direct URLs in Spotlight are upgraded to `https://` and validated before display/launch.
- **Verification:** Automated test suite verified 16 blocked malicious/disallowed URLs and 7 allowed URLs (all passed). Verified via codebase scan that zero unvalidated `Process.Start(uri)` calls remain.

#### H-3: Bare Executable Resolution (PATH Hijacking), Unvalidated AppID, and Auto-Execution of Risky Downloads
- **Files:** `src/Modules/SpotlightService.cs`, `src/Modules/SystemMonitor.cs`, `src/Modules/ScreenCaptureService.cs`, `src/UI/CommandCenterWindow.cs`, `src/UI/SettingsWindow.cs`
- **Issue:**
  - `ScanStartAppsPackaged` invoked bare `"powershell.exe"` with no timeout kill and did not validate returned `AppID` strings before passing them to `explorer.exe shell:AppsFolder\...`.
  - `StartExe`, `TryRevealInFolder`, and `SettingsWindow` launched bare executable names (`explorer.exe`, `calc.exe`, etc.) and interpolated paths into `explorer.exe /select,"..."` without checking for quotes/control chars.
  - `SystemMonitor.NotifyDownloadComplete` offered an **Open** action that executed newly downloaded `.exe`, `.bat`, `.ps1`, `.vbs`, `.lnk`, `.hta`, etc. directly.
- **Why It Matters:** PATH/CWD binary hijacking, argument injection, orphan PowerShell processes, and accidental malware execution from Downloads toast alerts.
- **Fix:** Resolved system executables strictly from Windows/System32 paths (`SecurityHelpers.GetSystemExePath`); used full `WindowsPowerShell\v1.0\powershell.exe` path with `Kill()` on timeout; validated packaged AppIDs via `IsValidAppUserModelId()`; validated paths against quotes/control chars in `TryRevealFileInExplorer()`; changed Download alerts for risky executable/script extensions to **Reveal** in Explorer instead of executing.
- **Verification:** Automated tests passed for `GetSystemExePath`, `IsValidAppUserModelId`, `IsRiskyExecutableExtension`, and `IsAllowedCaptureFile`. Static scan confirmed zero remaining bare `explorer.exe`/`powershell.exe`/`cmd.exe` `FileName` assignments.

---

### Medium Severity

#### M-1: Path Traversal Risk in Clipboard Image Storage
- **File:** `src/Modules/ClipboardManager.cs`
- **Issue:** `entry.ImageFileName` deserialized from `clipboard_history.json` was passed directly to `Path.Combine(_imagesDir, ...)` for reading and `File.Delete()`. A tampered JSON file with `..\..\...` could read or delete arbitrary files.
- **Fix:** Enforced `SecurityHelpers.IsSafeChildFileName(_imagesDir, name, ".png", out path)` in `PutEntryOnClipboard`, `LoadHistory`, and `DeleteImageFile`.
- **Verification:** Automated tests verified rejection of `..\..\x.png`, `../x.png`, `C:\evil.png`, `x.png:stream`, `x.exe`, and `sub\x.png`.

#### M-2: Plaintext Clipboard Storage, Secret Filtering Gaps, and Missing Spotlight History Clear
- **Files:** `src/Modules/ClipboardManager.cs`, `src/Modules/SpotlightService.cs`, `src/UI/SettingsWindow.cs`, `src/UI/IslandWindow.cs`, `src/Core/Logger.cs`
- **Issue:**
  - `clipboard_history.json` was stored as plaintext JSON on disk.
  - `LooksSensitive()` missed Bearer headers, DB connection strings with credentials, `api_key=`/`password=` pairs, and additional token prefixes (`glpat-`, `xoxs-`, `xapp-`, `rk_live_`, `hf_`, `npm_`, `ya29.`, `ASIA`).
  - `SpotlightService.StartUri` logged raw URIs (including search queries), and `Logger` did not strip CR/LF (log forging) or redact sensitive query parameters.
  - Clipboard popups displayed unredacted URL previews.
  - Spotlight lacked a UI control to clear usage/recent history.
- **Fix:** Encrypted `clipboard_history.json` with Windows DPAPI (`DataProtectionScope.CurrentUser`, `NOVADPAPI1:` header with automatic migration from legacy plaintext); expanded `LooksSensitive()` patterns; added CR/LF stripping + sensitive query redaction in `Logger` and Clipboard previews; removed raw URI logging from `StartUri`; added `ClearUsageHistory()` + **Clear Recent History** button in *Settings → Spotlight*.
- **Verification:** Automated tests passed for DPAPI round-trip/header/legacy detection, log CR/LF stripping & query redaction, and 6/6 `LooksSensitive` checks (using runtime-constructed synthetic strings).

#### M-3: Windows Search OLE DB Query & UNC Path Exposure
- **File:** `src/Modules/SpotlightService.cs`
- **Issue:** `QueryWindowsSearch` built SQL using string concatenation without stripping `[`, `]`, `;`, `\0`, CR/LF or bounding query length, and `ParseIndexedFolders` allowed UNC paths (`\\server\share`), which can trigger unintended SMB/NTLM traffic.
- **Fix:** Added `SecurityHelpers.IsSafeLocalSearchRoot()` (rejects UNC, relative, nonexistent, and `;`/`'` paths) and strengthened query escaping/bounding (max 64 chars).
- **Verification:** Automated tests verified rejection of `\\evil\share`, `//evil/share`, relative, nonexistent, and semicolon-containing paths.

#### M-4: Unbounded `WebClient` Network Calls & Missing Rate Validation
- **Files:** `src/Modules/LyricsService.cs`, `src/Modules/UnitConverter.cs`
- **Issue:** `WebClient.DownloadString` lacked explicit timeouts, response size limits, redirect downgrade protection, and exchange-rate validation (`NaN`/`Infinity`/negative rates).
- **Fix:** Replaced both with `SecurityHelpers.HttpGetBounded()` (HTTPS-only, TLS 1.2/1.3, `AllowAutoRedirect = false`, 6s timeout, 512 KB cap for LRCLIB / 256 KB cap for exchange rates). Validated every parsed currency rate is finite and `> 0`.
- **Verification:** Static scan confirmed zero remaining `WebClient`/`DownloadString` calls. Live network tests were **not** performed inside the offline sandbox.

#### M-5: Session-Global Named Mutex & Event in `SingleInstance`
- **File:** `src/Core/SingleInstance.cs`
- **Issue:** Used unscoped mutex/event names (`NovaIsland_SingleInstance_Mutex_v1`), allowing another user session on multi-user Windows hosts to collide with or block startup.
- **Fix:** Scoped both names to `Local\` plus a SHA-256 hash suffix derived from the current Windows user SID.
- **Verification:** Compiled cleanly; multi-user session contention was **not** tested live.

---

### Low Severity

- **L-1 (`SpotlightService.cs`):** The `search <query>` quick command bypassed `SpotlightSearchWeb` and `SpotlightEnableGoogleSearch` toggles. Fixed to respect both settings.
- **L-2 (`SettingsManager.cs`, `NotesWindow.cs`, `WorkspaceWindow.cs`, `UnitConverter.cs`, `SpotlightService.cs`, `ClipboardManager.cs`):** Added bounded file reads (`ReadFileBounded`), atomic writes (`WriteAtomicBytes`) to prevent JSON corruption, entry count cap (500) on clipboard load, and strict hex validation (`IsValidHexColor`) for `AccentColor`.
- **L-3 (`OverlayManager.cs`):** Added 512 KB size rotation (`.prev`) and `SanitizeLogText()` to `overlay-diag.log`.
- **L-4 (`installer/SetupApp.cs`):** Scoped `StopRunningInstance()` to kill only `NOVA-ISLAND.exe` matching the target install directory.

*(Also fixed/verified: `ScreenCaptureService.OpenPath` now checks `IsAllowedCaptureFile()` so only existing image/MP4 capture files are opened.)*

---

### Informational

- **I-1 (No HTML/CSS/JS Frontend or Third-Party Dependencies):** Verified zero HTML/CSS/JS assets, zero `eval()`, `innerHTML`, `localStorage`, CDN scripts, NuGet packages, or npm dependencies. `ThemeAndIcons.cs:433` calls `XamlReader.Parse` on a `const string` literal with zero dynamic/user input.
- **I-2 (No Hardcoded Secrets & No Elevation):** Final regex scan across `src/`, `installer/`, and `.github/` returned zero matches for API key patterns, private keys, emails, or developer usernames/paths. App and installer run strictly as standard user (no `requireAdministrator`).

---

## GitHub Release Preparation Added

- [`.gitignore`](.gitignore) — Excludes `build/`, `dist/`, compiled binaries, `.env*`, keys, logs, and local runtime JSON caches.
- [`SECURITY.md`](SECURITY.md) — Vulnerability reporting process, supported versions, privacy disclosures, data storage, and known limitations.
- [`.github/workflows/security.yml`](.github/workflows/security.yml) — Automated Gitleaks secret scanning, static unsafe-pattern checks, and Windows release build verification.

### Recommended GitHub Repository Settings (Manual Action)
Once pushed to GitHub, enable under **Settings → Code security**:
1. **Secret scanning** and **Push protection**
2. **Private vulnerability reporting**
3. **Dependabot alerts** & **Dependency review** (useful if external packages or actions are added later)
4. **Code scanning (CodeQL)** where supported for your repository plan
5. **Branch protection** requiring the `Security Checks` workflow to pass before merging

*(Note: No `.git` repository is currently initialized in this directory, so no git commit history was available to scan for previously committed secrets.)*

---

## Automated Tests Executed

Compiled and executed `SecurityTests.exe` against the rebuilt `dist/NOVA-ISLAND.exe`:

- **Result:** `89 passed, 0 failed`
- **Covered:**
  - Malformed, `javascript:`, `vbscript:`, `data:`, `file:`, `http://`, `ms-msdt:`, credential-bearing, CRLF, and oversized URL rejection (16 cases)
  - Allowed `https://` and Windows Settings URIs (7 cases)
  - Google Search URL HTTPS enforcement and XSS/special-character encoding (4 cases)
  - `ExpressionEvaluator` valid math & injection payload rejection (7 cases)
  - Clipboard image filename path traversal & ADS rejection (7 cases)
  - Spotlight local search root UNC & injection rejection (6 cases)
  - Capture file extension allowlist (3 cases)
  - Atomic write & bounded read (2 cases)
  - Command metacharacter & packaged AppID validation (8 cases)
  - Risky download executable extension detection (6 cases)
  - System executable full-path resolution (3 cases)
  - DPAPI encryption round-trip & legacy detection (4 cases)
  - Log CR/LF stripping & query-parameter redaction (4 cases)
  - Hex color validation (5 cases)
  - `ClipboardManager.LooksSensitive` heuristic checks (6 cases)

---

## Remaining Risks & Tests That Could Not Be Performed

- **No Git History Scan:** `.git` is not initialized in this folder; if the project was previously tracked elsewhere, inspect its commit history and rotate any exposed credentials.
- **Unsigned Executables:** Local builds are unsigned; Windows SmartScreen may display warnings on public release downloads unless code-signed.
- **Live GUI / System Integration Tests Not Run:** Interactive WPF UI flows (Clipboard paste, Spotlight keyboard shortcuts, Wi-Fi/Bluetooth toggles, screen recording, Defender/AV behavior) and live installer/uninstaller execution against `%LOCALAPPDATA%\Programs\NovaIsland` were not executed in this headless sandbox.
- **Live Network Tests Not Run:** Outbound HTTPS requests to `lrclib.net` and `open.er-api.com` (`HttpGetBounded` TLS 1.2/1.3 & timeout behavior) could not be tested live inside the offline sandbox.
- **Plaintext Local Notes/Settings:** `notes.json` and `settings.json` remain unencrypted JSON for simplicity; users should avoid storing secrets in Quick Notes.
- **Same-User Malware Boundary:** DPAPI protects clipboard history against other local accounts and offline access, not malicious code executing as the same signed-in Windows user.
- **External `ms-settings:` & Default Browser:** External URL opening relies on the user's Windows default browser; HTML `noopener`/`noreferrer` attributes do not apply to native OS browser launches.
