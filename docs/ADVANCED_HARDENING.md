# Advanced "Ahead-of-Time" Hardening & Zero-Ads Architecture

Every item here is **verified against Chromium 158 / Brave 1.100+** and genuinely works in production — no placebo flags or broken registry hacks.

---

## 1. Why Certain "Popular" Tweaks Were Intentionally Excluded
Many GitHub debloat `.bat`/`.reg` scripts copy dead or harmful Chromium keys. Based on source verification against `brave-core`, we explicitly exclude:

| Excluded Key | Why We Excluded It |
|---|---|
| `EnableDoNotTrack` | Does not exist in Chromium/Brave policy schema (`Unknown policy`). Use `BraveGlobalPrivacyControlEnabled`. |
| `MediaRecommendationsEnabled` | Dead handler since Chromium 89 (`Policy was removed`). |
| `PrivacySandboxAdTopicsEnabled` / `SiteEnabledAdsEnabled` / `PromptEnabled` | Deprecated/removed; Brave already disables Topics, FLEDGE, and Fenced Frames at compile/renderer level. |
| `ComponentUpdatesEnabled = 0` | **Harmful:** Freezes Brave Shields filter lists and security component updates while update checks still run. |
| `DefaultJavaScriptJitSetting = 2` | **Breaks WebAssembly** completely across Figma, codecs, games, and web tools. Instead, our `Citadel` preset uses `DefaultJavaScriptOptimizerSetting = 2` (disables TurboFan/Maglev JIT CVEs while keeping WebAssembly working via Liftoff!). |
| `DefaultCookiesSetting = 4` | Overrides per-site cookie rules and breaks Shields-down compatibility fixes. Use `DefaultBraveRemember1PStorageSetting = 2` or Brave **Auto-Shred** instead. |
| `DeveloperToolsAvailability = 2` | Breaks F12 DevTools, extension debugging, and Brave's Full-Page Screenshot tool. |
| `SyncDisabled = 1` | Permanently wipes the device out of its Brave Sync chain. (Leave optional unless you strictly want local-only). |
| `ChromeVariations = 1` or `2` | Blocks Brave's Griffin remote studies, which currently deliver **`StripImageMetadataV1`** (strips Facebook/Meta hidden IPTC tracking tags from downloaded/uploaded images) and **`WebGLBalancedFingerprintingProtection`**. |
| `NewTabPageLocation` | Marked `sensitive: true` in Chromium — silently ignored by Windows/macOS unless domain-joined or MDM-enrolled. |

---

## 2. The 4-Layer "Zero-Ads / Sovereign" Stack

### Layer 1: Encrypted Ad-Blocking DNS (Before Any Packet Leaves)
Mullvad discontinued its public free DoH endpoints on November 2, 2026. Live-verified alternatives:
- **Control D Free (Ads & Tracking):** `https://freedns.controld.com/p2`
- **AdGuard DNS:** `https://dns.adguard-dns.com/dns-query`
- **NextDNS / Control D Personal:** Custom URL via `-DohProvider Custom -CustomDohUrl "https://..."`

### Layer 2: Native Brave Shields + Verified Filter Arsenal
1. Ensure **Adblock-Only mode** is **OFF** in `brave://settings/shields`.
2. Set **Trackers & ads blocking** to **Aggressive** on `brave://settings/shields`.
3. Turn OFF **Allow Facebook logins / X embedded tweets / LinkedIn embedded posts**.
4. Import the lists in `filters/filter-lists.txt` under `brave://settings/shields/filters`.
5. Optional: Enable **Developer mode** at `brave://settings/shields/filters` to run native Rust-injected **Custom Scriptlets** (`filters/custom-rules-and-scriptlets.txt`) without needing a heavy userscript manager.

### Layer 3: Full Manifest V2 Power Extensions (`brave://settings/extensions/v2`)
Unlike Google Chrome, Brave hosts and preserves a curated Manifest V2 tier at:
`brave://settings/extensions/v2`
- **uBlock Origin (full MV2):** Optional if you want uBO's dynamic filtering matrix (`medium mode`: block 3rd-party scripts/frames globally, whitelist per site) on top of/alongside Brave Shields. *(Note: Avoid running redundant static blocklists in both Shields and uBO at once if RAM is tight; if using uBO medium mode, turn off redundant annoyance lists in one of them.)*
- **NoScript / uMatrix:** Available directly from Brave's MV2 page for zero-trust script execution.

### Layer 4: Identity & Storage Isolation ("Ahead of Time")
1. **Native Brave Containers (`brave://settings/braveContent` -> Enable Containers):**
   Create dedicated color-coded containers:
   - `Core / Personal`
   - `Google / YouTube` (traps Google's login cookie inside its container!)
   - `Work / Dev`
   - `Banking / Finance`
   - `Untrusted / Disposable`
2. **Site Auto-Shred (`brave://settings/shields` or site Shields panel):**
   Configure Auto-Shred (**Site Tabs Closed** or **App Close**) for sites you read without staying logged in, wiping cookies, localStorage, IndexedDB, and caches cleanly.
3. **Zero-AI, Zero-Ads Custom Search Engine (`brave://settings/search`):**
   If you use Google Search and hate AI Overviews & shopping bloat, add a custom search engine:
   - Name: `Google Web (Clean)`
   - Keyword: `gw`
   - URL: `https://www.google.com/search?q=%s&udm=14`
   Or use **Brave Search** (`https://search.brave.com/search?q=%s`), **Startpage**, or a self-hosted **SearXNG** instance.

---

## 3. Useful `brave://flags` Worth Checking
Only flags with real architectural impact:
- `brave://flags/#brave-webgl-balanced-fingerprinting-protections` -> **Enabled** (hardens WebGL/WebGPU adapter entropy)
- `brave://flags/#brave-strip-image-metadata-v1` -> **Enabled** (strips tracking tags like Meta FBMD from images)
- `brave://flags/#brave-clean-link-js-api` -> **Enabled** (cleans tracking parameters copied via JS copy buttons)
- `brave://flags/#enable-parallel-downloading` -> **Enabled** (faster multi-stream file downloads)
- `brave://flags/#brave-containers` -> **Enabled** (if not yet visible under `brave://settings/braveContent`)
- `brave://flags/#brave-shred` -> **Enabled** (if Auto-Shred controls are hidden on your channel)
