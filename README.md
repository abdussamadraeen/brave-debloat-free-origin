# Brave Debloat & Free Brave Origin (Windows, Linux, macOS)

> **Free Brave Origin alternative & full browser debloater — zero bloat, zero ads, zero telemetry, zero placebo policies.**  
> Verified against **Brave `1.100.59` / Chromium `158`**.

Turn standard **Brave Browser** into a clean, **Brave Origin**-grade, exploit-hardened browser using official system policies (`HKLM` Registry on Windows, `/etc/brave/policies/managed` on Linux, `/Library/Managed Preferences` on macOS) — **no binary patching**, **dry-run previews by default**, **1-click Windows GUI (`Brave-Free-Origin.bat`)**, **PowerShell CLI (`Invoke-BraveOrigin.ps1`)**, and **1-command backup & restore**.

---

## Official Brave Origin (Paid Win/macOS, Free on Linux) vs. This Suite

> **Note for Linux Users:** Official **Brave Origin** is **100% FREE on Linux** (install standalone via `curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh`, or enable the free tier inside regular Linux Brave at `brave://settings/system`), whereas on **Windows and macOS** official Brave Origin requires a paid license (~$60).

Even if you already run **free official Brave Origin on Linux**, official Origin only removes Brave's own monetization/extra services — it **does not** enforce the deeper network, exploit, Shields, or DNS protections included in `Sovereign` and `Citadel`:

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

If you run the standalone **free Linux Brave Origin binary**, pass `--official-origin` to `scripts/unix/apply-brave-origin.sh` (or use `policies/linux/brave-origin-addon-sovereign.json`) so the 13 already-compiled-out bloat keys are skipped and only live security, Shields, WebRTC, and DNS policies are written to `/etc/brave/policies/managed/`.

---

## Choose Your Windows Workflow (Both Included)

### Option 1: 1-Click Free Brave Origin GUI (Windows)
Double-click **`Brave-Free-Origin.bat`** to open the dark-mode GUI:
- Pick **`OriginCore`** (exact Free Brave Origin parity), **`Sovereign`** (recommended clean + hardened daily driver), or **`Citadel`** (maximum lockdown + V8 no-JIT).
- Toggle individual policies, choose encrypted ad-blocking DoH DNS (**Control D** / **AdGuard** / **Quad9**), fix **Adblock-Only mode**, preview changes safely (**Dry-Run**), **Apply to Brave**, or **Restore Backup** in one click.

### Option 2: PowerShell Debloat CLI (Dry-Run First)
```powershell
# 1. Inspect current Brave policies & profile health (read-only)
.\scripts\windows\Invoke-BraveOrigin.ps1 -Status

# 2. Dry-run preview Sovereign preset + Keep Speedreader/Wayback + Control D Adblock DNS (writes nothing)
.\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Sovereign -KeepSpeedreader -KeepWayback -DohProvider ControlD

# 3. Apply in Administrator PowerShell (auto-saves backup under backups\)
#    Add -FixAdblockOnlyMode (with Brave closed) if your Shields are stuck in Adblock-Only mode
.\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Sovereign -KeepSpeedreader -KeepWayback -DohProvider ControlD -Apply -FixAdblockOnlyMode

# 4. Revert back to your exact prior registry state anytime
.\scripts\windows\Invoke-BraveOrigin.ps1 -Undo -Apply
```

Verify inside Brave by visiting **`brave://policy`** and confirming every row shows **`Status: OK`**.

---

## Community Scripts Compared

| Project | Strengths | Caveats / Why This Suite Improves On It |
|---|---|---|
| **[ChaoticSi1ence/SlimBrave-Neo](https://github.com/ChaoticSi1ence/SlimBrave-Neo)** | Source-audited cross-platform tool (`AUDIT.md` against `brave-core`) with a *Brave Origin* preset. | Large monolithic GUI/TUI (~3,500-line PS1); no static `.reg`/`.json` presets or Shields custom scriptlet bundle. |
| **[osfv/BraveDebloater](https://github.com/osfv/BraveDebloater)** | Clean dry-run CLI, backups, undo, `-LockShields`, and DoH control. | Ships several keys verified inert/deprecated in Brave (`AutofillSettings`, `MediaRecommendationsEnabled`, `NTPCardsVisible`, `ShoppingListEnabled`). |
| **[TahaHydra/Brave-Free-Origin](https://github.com/TahaHydra/Brave-Free-Origin)** | Friendly Windows GUI modeled after Brave Origin with preview and restore. | Windows-only GUI; lacks Linux/macOS/static exports and modern exploit lockdowns. |
| **[ltx0101/SlimBrave](https://github.com/ltx0101/SlimBrave)** | Original Windows PowerShell GUI. | Outdated policy list (`EnableDoNotTrack`, `SafeBrowsingExtendedReportingEnabled`, `IPFSEnabled`). |
| **[flyingPenguinW/brave-origin](https://github.com/flyingPenguinW/brave-origin)** | Simple 1-file `.bat`/`.sh` script. | Forces opinionated lockouts (`DeveloperToolsAvailability=2`, `SyncDisabled=1`, `about:blank`, no-op `AlternateErrorPagesEnabled`). |

**What this repo guarantees:**
1. **Single Source of Truth (`config/policies.json`)**: Drives the Windows GUI, Windows CLI, Linux/macOS Bash script, and static `.reg` / `.json` / `.plist` files with zero drift.
2. **Zero Placebo Policies**: Every policy key is verified against `brave-core` / Chromium 158 (no dead `EnableDoNotTrack`, no `MediaRecommendationsEnabled`, no `ComponentUpdatesEnabled=0` footguns).
3. **Adblock-Only Trap Detection**: Automatically detects & repairs `adblock_only_mode_enabled` in `Local State` (which silently disables Brave fingerprinting, De-AMP, GPC, and third-party cookie blocking!).

---

## Preset Tiers

| Tier | Who It's For | What It Enforces |
|---|---|---|
| **`OriginCore`** (16 policies) | Exact parity with official **Brave Origin** | Strips Rewards/BAT, Sponsored Ads service, Leo AI, Local AI, Wallet/Web3, VPN, News, Talk, Playlist, Web Discovery, Speedreader, Wayback, Tor, Email Aliases / Brave Account banner, P3A, Stats Ping, Crash Reporting. |
| **`Sovereign`** *(Default — 48 policies)* | Best daily driver ("God-Mode Clean") | Everything in `OriginCore` + locks Shields Adblock/Farbling/Referrers/3P-Cookies/De-AMP/Debouncing/GPC/Query-Stripping ON, plugs WebRTC IP leaks, disables QUIC & Prefetch, blocks CDP Remote Debugging cookie theft, blocks sideloaded & `--load-extension` malware, blocks public-site LAN/localhost scanning, disables XSLT, enforces Per-Origin Site Isolation (`OriginKeyedProcessesEnabled`), enables Memory Saver, kills Background Mode & Cast LAN chatter. |
| **`Citadel`** (65 policies) | Maximum exploit resistance & privacy | Everything in `Sovereign` + kills V8 TurboFan/Maglev JIT compilers (`DefaultJavaScriptOptimizerSetting=2` while keeping WebAssembly!), forces Strict HTTPS across both Brave & Chromium engines, enables Windows Arbitrary Code Guard (`DynamicCodeSettings=1`), blocks font/screen/sensor/location/notification/USB/Serial/HID probing, Auto-forgets 1P storage on tab close, and disables built-in password/autofill stores. |

> Need to keep **Speedreader**, **Wayback Machine**, **Tor**, **QUIC**, **Remote Debugging**, or **LAN web apps**? Use the GUI toggles or pass `-KeepSpeedreader`, `-KeepWayback`, `-KeepTor`, `-AllowQuic`, `-AllowRemoteDebugging`, or `-AllowLocalNetworkAccess`.

---

## Linux / macOS & Static Exports

### Regular Brave on Linux / macOS
```bash
chmod +x scripts/unix/apply-brave-origin.sh

# Dry-run preview
./scripts/unix/apply-brave-origin.sh --preset Sovereign --doh ControlD

# Apply system policy
sudo ./scripts/unix/apply-brave-origin.sh --preset Sovereign --doh ControlD --apply

# Remove / undo
sudo ./scripts/unix/apply-brave-origin.sh --undo --apply
```

### Already Running Free Official Linux Brave Origin?
Install official free Brave Origin on Linux (`curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh`), then layer Sovereign network/exploit/Shields/DoH hardening on top (skipping the 13 keys Origin already compiled out):
```bash
sudo ./scripts/unix/apply-brave-origin.sh --preset Sovereign --doh ControlD --official-origin --apply
```

Static exports pre-generated from `config/policies.json` live under `policies/` (`.reg` for Windows, `.json` for Linux — including `policies/linux/brave-origin-addon-sovereign.json`, `.plist` for macOS). Regenerate after editing `config/policies.json`:
```powershell
.\scripts\windows\Invoke-BraveOrigin.ps1 -ExportStatic
```

---

## Repository Layout

```text
brave-debloat-free-origin/
├── Brave-Free-Origin.bat             # 1-click Windows GUI launcher (auto-elevates)
├── config/
│   └── policies.json                 # Single source of truth (Brave 1.100 / Cr158)
├── scripts/
│   ├── windows/
│   │   ├── BravePolicyCore.ps1       # Shared engine (presets, backup/restore, Local State repair)
│   │   ├── Brave-Free-Origin-GUI.ps1 # Windows Forms dark-mode GUI
│   │   └── Invoke-BraveOrigin.ps1    # Dry-run-first PowerShell CLI & static exporter
│   └── unix/
│       └── apply-brave-origin.sh     # Linux & macOS installer
├── policies/
│   ├── windows/*.reg                 # Generated UTF-16LE Windows Registry exports + undo
│   ├── linux/*.json                  # Generated /etc/brave/policies/managed JSONs
│   └── macos/*.plist                 # Generated macOS Managed Preferences plist
├── filters/
│   ├── filter-lists.txt              # Live-verified HaGeZi + Bypass Paywalls Clean URLs
│   └── custom-rules-and-scriptlets.txt
└── docs/
    ├── ADVANCED_HARDENING.md         # Containers, Auto-Shred, MV2 uBlock, &udm=14, Flags
    └── SETTINGS_AUDIT.md             # Full profile & privacy audit guide
```
