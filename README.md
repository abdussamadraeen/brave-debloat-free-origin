# BraveClean Enterprise — Free Brave Origin & Ad-Free Console

> **Turn standard Brave into a clean, ad-free, telemetry-free, Brave Origin-grade browser in under 60 seconds.**  
> **Native Windows WPF Console** + **PowerShell CLI** + **Linux/macOS Auto-Installer** + **Automated CI Verification**.  
> Verified against **Brave `1.100.59` / Chromium `158`**. **100% reversible** (automatic backups + 1-click undo).

---

## ⚡ Quick Start — Choose Your Operating System

### 🪟 Windows (Normal Users — Modern Desktop Console)
1. **Option A (1-Line PowerShell — Fastest):**  
   Open **PowerShell**, paste this line, and press Enter to open the **BraveClean Enterprise** GUI:
   ```powershell
   irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex
   ```
   *(Zero-click auto-apply: `$env:BRAVE_AUTO_APPLY='1'; irm https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.ps1 | iex`)*

2. **Option B (No Terminal — Download ZIP):**  
   Click **`<> Code` -> `Download ZIP`** -> Extract -> Double-click **`BraveClean.bat`** -> Pick **`Recommended Clean`** -> Click **`Apply Selected to Brave`**.  
   *(If your PC blocks scripts/PowerShell, just double-click [`policies/windows/brave-clean.reg`](policies/windows/brave-clean.reg) directly — zero scripts needed!)*

### 🔧 Windows CLI / Troubleshooting (If Scripts Are Blocked)
If running PowerShell `.ps1` scripts directly gives *"running scripts is disabled on this system"*, prefix with `-ExecutionPolicy Bypass`:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Invoke-BraveOrigin.ps1 -Preset Clean -DohProvider ControlD -Apply
```

### 🐧 Linux & 🍎 macOS (Auto-Detects OS & Free Official Brave Origin)
**Preview first (safe dry-run):**
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | bash
```
**Apply everything at once:**
```bash
curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | sudo bash -s -- --apply
```
*(Automatically switches to `--official-origin` on Linux if you already run standalone free `brave-origin`.)*

---

## 🧭 Simple Mode Names (No Jargon)

| Mode | Rules | Who It's For | What It Does |
|---|---|---|---|
| **`Origin`** *(Free Brave Origin)* | 16 | Exact **Brave Origin** parity | Removes Rewards, Crypto Wallet, Leo AI, Local AI, VPN, News, Talk, Playlist, Web Discovery, Speedreader, Wayback, Tor, Brave Account banner & Telemetry. Zero breakage. |
| **`Clean`** *(Recommended Default)* | 48 | Best everyday ad-free setup | Everything in `Origin` + locks Shields & Anti-Fingerprinting ON (beats Adblock-Only mode), plugs WebRTC IP leaks, disables QUIC & Prefetch, blocks malware/sideloaded extensions, blocks CDP cookie theft & LAN scanning, enables Per-Origin Site Isolation & Memory Saver. |
| **`Strict`** *(Maximum Lockdown)* | 65 | High-security / paranoid mode | Everything in `Clean` + disables V8 JS JIT compilers (keeps WebAssembly working!), forces Strict HTTPS everywhere, enables Windows Arbitrary Code Guard (ACG), locks camera/location/fonts/screen/USB/clipboard permissions & auto-clears site storage on close. |

---

## 🗺️ Inside-Out Navigation Map (Plain-English Guide)

| What You Need | Open This File / Folder | What It Does |
|---|---|---|
| **Windows Desktop App** | [`BraveClean.bat`](BraveClean.bat) | Opens the modern dark WPF console with search, category tabs, risk tags, DNS selector, backup & undo. |
| **Zero-Ad Filter Lists** | [`filters/filter-lists.txt`](filters/filter-lists.txt) | 3 live-verified URLs to paste into `brave://settings/shields/filters` (HaGeZi PRO + TIF + Bypass Paywalls Clean). |
| **Scriptlets & Cosmetic Rules** | [`filters/custom-rules-and-scriptlets.txt`](filters/custom-rules-and-scriptlets.txt) | Kills "Sign in with Google" popups, app banners, login walls + right-click/copy unlocker. |
| **Containers, uBlock MV2 & `&udm=14`** | [`docs/ADVANCED_HARDENING.md`](docs/ADVANCED_HARDENING.md) | Step-by-step power features (Native Tab Containers, Auto-Shred, Manifest V2 uBlock Origin, clean Google Web search). |
| **Avoid Hidden Brave Privacy Traps** | [`docs/SETTINGS_AUDIT.md`](docs/SETTINGS_AUDIT.md) | Explains the Adblock-Only trap, WebRTC leaks, and safe defaults. |
| **Static Policy Files (No Scripts)** | [`policies/`](policies/) | Pre-built Windows `.reg` ([`brave-clean.reg`](policies/windows/brave-clean.reg), [`brave-undo.reg`](policies/windows/brave-undo.reg)), Linux `.json`, macOS `.plist`. |
| **PowerShell CLI (Automation)** | [`scripts/windows/Invoke-BraveOrigin.ps1`](scripts/windows/Invoke-BraveOrigin.ps1) | Scriptable CLI (`-Preset Origin|Clean|Strict`, `-DohProvider`, `-Status`, `-Undo`, `-ExportStatic`). |
| **Single Source of Truth** | [`config/policies.json`](config/policies.json) | Drives the GUI, CLI, Unix script, static exports, and CI tests with zero drift. |

---

## Official Brave Origin (Free on Linux / Paid on Win & macOS) vs. BraveClean

> **Linux Tip:** Official **Brave Origin** is **100% FREE on Linux** (`curl -fsS https://dl.brave.com/install.sh | FLAVOR=origin sh` or `brave://settings/system`), whereas on Windows and macOS it costs ~$60. Even on Linux, running `--official-origin` (or `policies/linux/brave-origin-addon-clean.json`) adds Shields locking, WebRTC leak protection, malware-extension blocks, Per-Origin isolation, and encrypted DoH that official Origin doesn't set!

---

## ✅ 60-Second Checklist After Applying
1. Close and reopen Brave, then open **`brave://policy`** — verify every rule shows **`Status: OK`**.
2. Open **`brave://settings/shields`** — verify **Use Adblock-Only mode** is **OFF** and set **Trackers & ads blocking** to **Aggressive**.
3. Open **`brave://settings/shields/filters`** — click **Copy 3 Adblock Filter List URLs** in the GUI and paste them under *Add custom filter lists*.
4. Open **`brave://settings/braveContent`** — turn **Enable Containers** **ON** to isolate Google, Banking, Shopping, and Work tabs.

---

## Verified Engineering & CI
Every push runs automated validation via GitHub Actions (`.github/workflows/ci.yml` + `tests/Verify-Suite.ps1`) on `windows-latest` and `ubuntu-latest`:
- JSON schema & alias resolution integrity
- PowerShell AST syntax & strict-mode checks across all `.ps1` modules
- Headless WPF XAML construction & live search filter test
- Static `.reg` (UTF-16LE), BOM-less `.json` array types, and `.plist` XML verification
- Linux & macOS Bash syntax and dry-run verification
