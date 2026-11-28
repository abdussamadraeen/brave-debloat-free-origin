# Brave Debloat & Free Brave Origin (Windows, Linux, macOS)

> **Turn standard Brave into a clean, zero-ads, zero-telemetry, Brave Origin-grade browser in under 60 seconds.**  
> Verified against **Brave `1.100.59` / Chromium `158`**. **100% reversible** (automatic backups + 1-click restore).

---

## ⚡ Quick Start — Apply Everything for Your Machine

Pick your operating system below. **Nothing modifies your browser until you confirm / pass `--apply`**.

### 🪟 Windows (Normal Users — Click & Go GUI)
1. **Option A (1-Line PowerShell — Fastest):**  
   Open **PowerShell**, paste this line, and press Enter (opens the 1-Click GUI):
   ```powershell
   irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex
   ```
   *(Want zero clicks? Run as Admin with auto-apply: `$env:BRAVE_AUTO_APPLY='1'; irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex`)*

2. **Option B (No Terminal — Download ZIP):**  
   Click **`<> Code` -> `Download ZIP`** at the top right -> Extract the folder -> Double-click **`Brave-Free-Origin.bat`** -> Click **`Apply to Brave`**.

### 🐧 Linux & 🍎 macOS (Auto-Detects Your OS & Brave Origin)
First **preview** what will change (safe dry-run, edits nothing):
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | bash
```
Then **apply everything at once** (auto-detects Linux vs macOS, and automatically switches to `--official-origin` if you already run standalone free Linux `brave-origin`):
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | sudo bash -s -- --apply
```

---

## 🗺️ How to Navigate This Repo (Plain-English Map)

Don't know which folder to click? Every file in this repository has one clear job:

| If You Want To... | Open This File / Folder | Plain-English Purpose |
|---|---|---|
| **Apply / Undo with a GUI (Windows)** | [`Brave-Free-Origin.bat`](Brave-Free-Origin.bat) | Double-click launcher that opens the dark-mode GUI (`Sovereign` / `OriginCore` / `Citadel` + DoH + Undo). |
| **Kill 99.9% of Ads, Trackers & Paywalls** | [`filters/filter-lists.txt`](filters/filter-lists.txt) | Copy-paste these 3 verified URLs into `brave://settings/shields/filters` (HaGeZi PRO + TIF + Bypass Paywalls Clean). |
| **Remove Login Popups & Unlock Copy/Right-Click** | [`filters/custom-rules-and-scriptlets.txt`](filters/custom-rules-and-scriptlets.txt) | Extra cosmetic rules + Brave Developer Mode scriptlets. |
| **Enable Containers, uBlock MV2 & Clean Google (`&udm=14`)** | [`docs/ADVANCED_HARDENING.md`](docs/ADVANCED_HARDENING.md) | Step-by-step guide for browser features scripts cannot click for you (Containers, Auto-Shred, MV2 extensions, `brave://flags`). |
| **Fix Hidden Brave Privacy Traps (Adblock-Only, WebRTC)** | [`docs/SETTINGS_AUDIT.md`](docs/SETTINGS_AUDIT.md) | Explains why "Adblock-Only mode" silently turns off 13 Shields protections and how to avoid common Brave traps. |
| **Import Without Running Scripts (`.reg` / `.json` / `.plist`)** | [`policies/`](policies/) | Pre-generated static policy files ([Windows `.reg`](policies/windows/), [Linux `.json`](policies/linux/), [macOS `.plist`](policies/macos/)) + [`brave-undo.reg`](policies/windows/brave-undo.reg). |
| **Use PowerShell Automation CLI (Windows)** | [`scripts/windows/Invoke-BraveOrigin.ps1`](scripts/windows/Invoke-BraveOrigin.ps1) | Scriptable CLI (`-Status`, `-Preset`, `-DohProvider`, `-FixAdblockOnlyMode`, `-Undo`, `-ExportStatic`). |
| **Audit Every Single Policy Applied** | [`config/policies.json`](config/policies.json) | Single source of truth driving every script, GUI, `.reg`, `.json`, and `.plist` in this repo. |

---

## ✅ 60-Second Checklist After Running the Installer
Scripts handle all OS/engine policies and encrypted DNS automatically. To complete the full "Zero-Ads / Ahead-of-Time" stack inside Brave:
1. **Close & reopen Brave completely**, then visit **`brave://policy`** — verify every entry shows **`Status: OK`**.
2. Open **`brave://settings/shields`** — verify **Use Adblock-Only mode** is **OFF** and set **Trackers & ads blocking** to **Aggressive**.
3. Open **`brave://settings/shields/filters`** — paste the 3 custom filter URLs from [`filters/filter-lists.txt`](filters/filter-lists.txt).
4. Open **`brave://settings/braveContent`** — turn **Enable Containers** **ON** to isolate Google, Banking, Shopping, and Work tabs.

---

## Official Brave Origin (Paid Win/macOS, Free on Linux) vs. This Suite

> **Note for Linux Users:** Official **Brave Origin** is **100% FREE on Linux** (install standalone via `curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh`, or enable the free tier inside regular Linux Brave at `brave://settings/system`), whereas on **Windows and macOS** official Brave Origin requires a paid license (~$60).

Even if you already run **free official Brave Origin on Linux**, official Origin only strips Brave's own bloat (16 keys) — it **does not** enforce the deeper network, exploit, Shields, or DNS protections included in `Sovereign` and `Citadel`:

| Capability | Official Brave Origin (Linux: Free / Win & macOS: Paid) | This Suite (`OriginCore`) | This Suite (`Sovereign` / `Citadel`) |
|---|---|---|---|
| **Price** | Free (Linux) / Paid ~$60 (Win & macOS) | **Free (All OS)** | **Free (All OS)** |
| **Strips Rewards, Wallet, Leo, Local AI, VPN, News, Talk, Playlist, Tor, P3A, Stats** | Compiled out (standalone) / Hidden | Disabled via Policy | Disabled via Policy |
| **Enforces Shields (Adblock, Farbling, Referrers, 3P Cookies, De-AMP, GPC) against Adblock-Only Mode** | No | No | **Yes** |
| **Plugs WebRTC IP Leaks (`disable_non_proxied_udp`) & Disables QUIC** | No | No | **Yes** |
| **Blocks CDP Remote Debugging Cookie Theft (`RemoteDebuggingAllowed=0`)** | No | No | **Yes** |
| **Blocks Sideloaded & `--load-extension` Malware + Public-to-LAN/Localhost Scans** | No | No | **Yes** |
| **Per-Origin Site Isolation (`OriginKeyedProcessesEnabled`) & Disables XSLT** | No | No | **Yes** |
| **V8 No-JIT Exploit Defense (`DefaultJavaScriptOptimizerSetting=2`) + Windows ACG (`Citadel`)** | No | No | **Yes (`Citadel`)** |
| **Encrypted Ad-Blocking DNS-over-HTTPS (Control D / AdGuard)** | Manual | Optional | **Optional 1-Flag** |

---

## Preset Tiers Explained

| Tier | Policies | Who It's For | What It Does |
|---|---|---|---|
| **`OriginCore`** | 16 | Exact **Brave Origin** parity | Strips Rewards/BAT, Sponsored Ads service, Leo AI, Local AI, Wallet/Web3, VPN, News, Talk, Playlist, Web Discovery, Speedreader, Wayback, Tor, Email Aliases / Brave Account banner, P3A, Stats Ping, Crash Reporting. Keeps Sync & DevTools intact. |
| **`Sovereign`** *(Default)* | 48 | Best daily driver ("God-Mode Clean") | Everything in `OriginCore` + enforces Shields Adblock/Farbling/Referrers/3P-Cookies/De-AMP/Debouncing/GPC/Query-Stripping, plugs WebRTC IP leaks, disables QUIC & Prefetch, closes CDP cookie theft, blocks sideloaded & `--load-extension` malware, blocks public-site LAN/localhost scans, disables XSLT, enables Per-Origin Site Isolation, enables Memory Saver, kills Background Mode & Cast LAN chatter. |
| **`Citadel`** | 65 | Maximum exploit resistance | Everything in `Sovereign` + kills V8 TurboFan/Maglev JIT compilers (`DefaultJavaScriptOptimizerSetting=2` while keeping WebAssembly!), enforces Strict HTTPS across both Brave & Chromium engines, enables Windows Arbitrary Code Guard (`DynamicCodeSettings=1`), blocks font/screen/sensor/location/notification/USB/Serial/HID probing, Auto-forgets 1P storage on tab close, and disables built-in password/autofill stores. |

---

## Advanced CLI Usage & Undo

### Windows PowerShell CLI
```powershell
# Inspect current policies & Adblock-Only mode health (read-only)
.\scripts\windows\Invoke-BraveOrigin.ps1 -Status

# Dry-run preview (keep Speedreader + Wayback + Control D ad-blocking DNS)
.\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Sovereign -KeepSpeedreader -KeepWayback -DohProvider ControlD

# Apply in Administrator PowerShell (auto-saves backup under backups\)
.\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Sovereign -KeepSpeedreader -KeepWayback -DohProvider ControlD -Apply -FixAdblockOnlyMode

# Undo / restore exact prior registry state anytime
.\scripts\windows\Invoke-BraveOrigin.ps1 -Undo -Apply
```

### Linux & macOS CLI
```bash
# Regular Brave
sudo ./scripts/unix/apply-brave-origin.sh --preset Sovereign --doh ControlD --apply

# Standalone Free Linux Brave Origin (skips 13 already-compiled-out bloat keys)
sudo ./scripts/unix/apply-brave-origin.sh --preset Sovereign --doh ControlD --official-origin --apply

# Remove / undo
sudo ./scripts/unix/apply-brave-origin.sh --undo --apply
```

---

## Community Scripts Compared

| Project | Strengths | Caveats / Why This Suite Improves On It |
|---|---|---|
| **[ChaoticSi1ence/SlimBrave-Neo](https://github.com/ChaoticSi1ence/SlimBrave-Neo)** | Source-audited cross-platform tool (`AUDIT.md` against `brave-core`) with a *Brave Origin* preset. | Large monolithic GUI/TUI (~3,500-line PS1); no static `.reg`/`.json` presets or Shields custom scriptlet bundle. |
| **[osfv/BraveDebloater](https://github.com/osfv/BraveDebloater)** | Clean dry-run CLI, backups, undo, `-LockShields`, and DoH control. | Ships several keys verified inert/deprecated in Brave (`AutofillSettings`, `MediaRecommendationsEnabled`, `NTPCardsVisible`, `ShoppingListEnabled`). |
| **[TahaHydra/Brave-Free-Origin](https://github.com/TahaHydra/Brave-Free-Origin)** | Friendly Windows GUI modeled after Brave Origin with preview and restore. | Windows-only GUI; lacks Linux/macOS/static exports and modern exploit lockdowns. |
| **[ltx0101/SlimBrave](https://github.com/ltx0101/SlimBrave)** | Original Windows PowerShell GUI. | Outdated policy list (`EnableDoNotTrack`, `SafeBrowsingExtendedReportingEnabled`, `IPFSEnabled`). |
| **[flyingPenguinW/brave-origin](https://github.com/flyingPenguinW/brave-origin)** | Simple 1-file `.bat`/`.sh` script. | Forces opinionated lockouts (`DeveloperToolsAvailability=2`, `SyncDisabled=1`, `about:blank`, no-op `AlternateErrorPagesEnabled`). |

---

## Repository Structure

```text
brave-debloat-free-origin/
├── install.ps1                       # 1-line Windows downloader + GUI/auto-apply launcher
├── install.sh                        # 1-line Linux/macOS downloader + OS/Origin auto-detector
├── Brave-Free-Origin.bat             # 1-click Windows GUI launcher (auto-elevates)
├── config/policies.json              # Single source of truth (Brave 1.100 / Cr158)
├── scripts/
│   ├── windows/
│   │   ├── BravePolicyCore.ps1       # Shared engine (presets, backup/restore, Local State repair)
│   │   ├── Brave-Free-Origin-GUI.ps1 # Windows Forms dark-mode GUI
│   │   └── Invoke-BraveOrigin.ps1    # Dry-run-first PowerShell CLI & static exporter
│   └── unix/apply-brave-origin.sh    # Linux & macOS installer
├── policies/                         # Pre-generated .reg (Win), .json (Linux), .plist (macOS)
├── filters/                          # Ready-to-paste adblock filter URLs & scriptlets
└── docs/                             # Advanced hardening & settings audit guides
```
