# BraveClean — Free Brave Origin & Privacy Setup

Configure Brave to strip out Crypto Wallet, BAT Rewards, Leo AI, VPN prompts, Brave News, telemetry, and tracking using Brave's native policies. Includes a fast Windows desktop console, PowerShell CLI, Linux/macOS installer, and static policy files.

Every change uses official Chromium/Brave Group Policies and saves timestamped backups before writing anything. Verified on Brave `1.100.59` (Chromium `158`).

---

## Quick Start

### Windows

**Option 1: One-line PowerShell install**
Open PowerShell, run this command, pick a preset, and click **Apply Changes**:
```powershell
irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex
```
*(Unattended apply with `Clean`, Control D encrypted DNS, and Vertical Tabs: `$env:BRAVE_AUTO_APPLY='1'; irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex`)*

**Option 2: Download ZIP**
1. Click **Code -> Download ZIP** and extract it.
2. Double-click [`BraveClean.bat`](BraveClean.bat).
3. Keep the default **Clean** preset (Vertical Tabs and Adblock-Only protection are pre-selected) and click **Apply Changes**.

*(If scripts are blocked on your PC, double-click [`policies/windows/brave-clean.reg`](policies/windows/brave-clean.reg) directly. To undo later, double-click [`policies/windows/brave-undo.reg`](policies/windows/brave-undo.reg).)*

### Windows CLI (Manual / Scripting)
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Clean -DohProvider ControlD -FixAdblockOnlyMode -ApplyCleanLayout -Apply
```

### Linux & macOS
**Dry-run preview (nothing modified):**
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | bash
```
**Apply system policies, Vertical Tabs layout, and Adblock-Only fix:**
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | sudo bash -s -- --vertical-tabs --fix-adblock-only --apply
```
*(Automatically switches to `--official-origin` on Linux if standalone `brave-origin` is installed.)*

---

## Presets

| Preset | Rules (Win / Linux) | What It Does |
|---|---|---|
| `Origin` | 16 / 15 | Matches paid Brave Origin: disables Rewards, Crypto Wallet, Leo AI, Local AI, VPN, News, Talk, Playlist, Web Discovery, Speedreader, Wayback prompts, Tor, Brave Account banners, and telemetry. |
| `Clean` *(Default)* | 49 / 48 | `Origin` + locks Shields ad/tracker blocking and anti-fingerprinting ON, blocks WebRTC IP leaks, disables QUIC and background preloading, blocks error-page lookups, blocks sideloaded extensions and `--load-extension`, blocks LAN scanning and CDP debugging, and enables Per-Origin isolation + Memory Saver. |
| `Strict` | 67 / 65 | `Clean` + disables V8 JavaScript JIT compilers (keeps WebAssembly), forces HTTPS-Only everywhere, shows full URLs in the address bar, enables Windows Arbitrary Code Guard (ACG), blocks site notifications/location/sensors/fonts/USB/serial/HID, and clears site cookies on tab close. |

---

## What Is Included

| Purpose | File / Folder | Details |
|---|---|---|
| Windows GUI | [`BraveClean.bat`](BraveClean.bat) | Opens the dark WPF console with Quick Setup, virtualized All Rules search, filter copy helpers, and backup restore. |
| Filter Lists | [`filters/filter-lists.txt`](filters/filter-lists.txt) | 3 verified custom filter URLs (`HaGeZi Multi PRO`, `HaGeZi TIF`, `Bypass Paywalls Clean`) for `brave://settings/shields/filters`. |
| Cosmetic Rules | [`filters/custom-rules-and-scriptlets.txt`](filters/custom-rules-and-scriptlets.txt) | Rules to remove Google One-Tap login popups, app banners, login modals, plus a right-click/copy scriptlet. |
| Privacy Traps & Settings | [`docs/SETTINGS_AUDIT.md`](docs/SETTINGS_AUDIT.md) | Explains the hidden Adblock-Only trap, WebRTC leaks, and recommended Shields toggles. |
| Hardening Guide | [`docs/ADVANCED_HARDENING.md`](docs/ADVANCED_HARDENING.md) | Explains excluded placebo/broken policies, Native Containers, uBlock Origin MV2, and clean search URLs. |
| Static Policy Files | [`policies/`](policies/) | Pre-generated Windows `.reg`, Linux `.json`, and macOS `.plist` files if you prefer zero scripts. |
| PowerShell CLI | [`scripts/windows/Invoke-BraveOrigin.ps1`](scripts/windows/Invoke-BraveOrigin.ps1) | Automation script (`-Preset Origin|Clean|Strict`, `-DohProvider`, `-Status`, `-Undo`, `-ExportStatic`). |
| Shared Policy Manifest | [`config/policies.json`](config/policies.json) | Single manifest driving the GUI, CLI, Unix script, static files, and tests. |

---

## Official Brave Origin on Linux vs. BraveClean

Official **Brave Origin** is free on Linux (`curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh`). Even when running official Brave Origin on Linux, running BraveClean with `--official-origin` (or [`policies/linux/brave-origin-addon-clean.json`](policies/linux/brave-origin-addon-clean.json)) adds Shields policy locking, WebRTC leak blocking, extension hardening, Per-Origin isolation, and encrypted DNS that Origin alone does not configure.

---

## Quick Verification After Applying
1. Restart Brave and open `brave://policy` — every rule should show `Status: OK`.
2. Open `brave://settings/shields` — confirm **Use Adblock-Only mode** is **OFF** and set **Trackers & ads blocking** to **Aggressive**.
3. Open `brave://settings/shields/filters` — click **Copy All 3 URLs** in the GUI under **Filters & Browser** and paste them under custom filter lists.
4. Open `brave://settings/braveContent` — enable **Containers** if you want separate cookie jars for Google, Work, and Banking tabs.
