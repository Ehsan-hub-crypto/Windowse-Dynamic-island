# Security Policy

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |

Only the latest release on the default branch receives security updates.

## Reporting a Vulnerability

If you discover a security vulnerability in **NOVA ISLAND**, please **do not** open a public GitHub issue.

1. Use **GitHub Private Vulnerability Reporting** (*Security → Report a vulnerability*) on the repository once published.
2. Include:
   - Affected file(s) and version.
   - Steps to reproduce or a safe proof of concept.
   - Expected vs. actual behavior and potential impact.
3. Please allow reasonable time for triage and a fix before public disclosure.

## Security Practices

- **No hardcoded secrets or telemetry:** NOVA ISLAND uses zero API keys, zero analytics, and zero ads.
- **No third-party package dependencies:** Compiled directly with Windows built-in .NET Framework 4.8 and WinRT metadata.
- **Standard user privileges only:** Neither the app nor its per-user installer requests Administrator elevation (`requireAdministrator`), and UIPI boundaries are respected.
- **Safe URI & process handling:** External URLs are validated to allow only `https://` (no embedded credentials or control characters) and explicitly allowlisted Windows Settings URIs (`ms-settings:...`, `ms-availablenetworks:`). `javascript:`, `file:`, `data:`, and unencrypted `http://` links are blocked. System executables are resolved strictly from Windows / System32 paths.
- **Safe calculator:** Spotlight evaluates arithmetic using a custom recursive-descent parser with zero `eval` or dynamic code execution.
- **Safe download alerts:** Clicking a download toast for risky executable/script extensions (`.exe`, `.msi`, `.bat`, `.ps1`, `.vbs`, `.js`, `.lnk`, etc.) reveals the file in Explorer rather than executing it.
- **Encrypted local clipboard history:** Stored under `%LOCALAPPDATA%\NovaIsland\clipboard_history.json` protected with Windows DPAPI (`DataProtectionScope.CurrentUser`).
- **Path validation:** Clipboard image filenames are strictly validated against path traversal, and Spotlight indexed folders reject UNC (`\\server\share`) paths.
- **Bounded HTTPS networking:** Optional public API requests use TLS 1.2/1.3, disable automatic redirects, enforce timeouts, and cap response sizes.

## Data Handling & Privacy

All user data stays 100% local in `%LOCALAPPDATA%\NovaIsland`:

- `settings.json` — Preferences and shortcuts.
- `clipboard_history.json` — DPAPI-encrypted clipboard history (respects Windows privacy formats `ExcludeClipboardContentFromMonitorProcessing`, `CanIncludeInClipboardHistory`, `Clipboard Viewer Ignore`, built-in password-manager exclusions, and best-effort secret pattern filtering).
- `clipboard_images/` — Local thumbnails for copied images (when enabled).
- `notes.json` — Local scratchpad notes.
- `spotlight_usage.json` — App/action usage counts for ranking (clearable from *Settings → Spotlight → Clear Recent History*).
- `currency_rates.json` — Cached public exchange rates from `open.er-api.com`.
- `logs/` — Sanitized diagnostic logs (CR/LF stripped, sensitive query parameters redacted, size-rotated).

### Optional Outbound HTTPS Requests

NOVA ISLAND sends data externally **only** in these cases:

1. **Web Search (user action only):** Selecting a search result or pressing `Ctrl+Enter` opens the URL-encoded query in your default browser (Google, Bing, DuckDuckGo, YouTube, Wikipedia, or GitHub). Queries are never sent automatically while typing.
2. **Currency Rates (configurable):** When *Live Currency Rates* is enabled in Spotlight settings, fetches public USD exchange rates from `https://open.er-api.com/v6/latest/USD` (no API key, cached locally for 12 hours).
3. **Lyrics Lookup (when expanded lyrics panel is enabled):** Sends the active track title and artist to `https://lrclib.net/api/get` over HTTPS to retrieve synced/plain lyrics. Toggle off via the lyrics icon in the expanded Music bar.

## Known Security Limitations

- **Best-effort sensitive clipboard filtering:** Heuristic regexes cannot detect every arbitrary password or custom token format. Always use a password manager that sets Windows clipboard privacy flags and keep *Excluded Apps* configured.
- **DPAPI scope:** Clipboard encryption uses `DataProtectionScope.CurrentUser`, protecting against other local accounts and offline disk reads, but not malware already running as the same signed-in Windows user.
- **Notes & settings stored in plaintext JSON:** `notes.json` and `settings.json` are local plaintext JSON files — do not store passwords or secrets in Quick Notes.
- **Unpackaged app signing:** Local builds are unsigned unless code-signed during release packaging; Windows SmartScreen may warn on unsigned installers.
- **Windows UIPI & fullscreen:** Elevated (Administrator) windows cannot be drawn over by non-elevated overlays by Windows design.
