# Hardening Notes & Clean Browser Setup

Every policy and preference listed here is verified against Brave `1.100.59` / Chromium `158`.

---

## 1. Harmful or Dead Policies Intentionally Excluded
Many debloat scripts copy deprecated or destructive Chromium registry keys. We exclude these from [`config/policies.json`](../config/policies.json):

| Excluded Policy | Reason |
|---|---|
| `EnableDoNotTrack` | Deprecated / `Unknown policy` in modern Chromium; use `BraveGlobalPrivacyControlEnabled`. |
| `MediaRecommendationsEnabled` | Removed in Chromium 89. |
| `PrivacySandboxAdTopicsEnabled` / `SiteEnabledAdsEnabled` / `PromptEnabled` | Brave already strips Topics, FLEDGE, and Fenced Frames from the browser. |
| `ComponentUpdatesEnabled = 0` | Freezes Brave Shields adblock filter lists and security component updates. |
| `DefaultJavaScriptJitSetting = 2` | Disables WebAssembly too, breaking Figma, media codecs, and web tools. Our `Strict` preset uses `DefaultJavaScriptOptimizerSetting = 2`, which turns off TurboFan/Maglev JS JIT while keeping WebAssembly working via Liftoff. |
| `DefaultCookiesSetting = 4` | Overrides per-site Shields rules and breaks normal logins; use `DefaultBraveRemember1PStorageSetting = 2` (in `Strict`) or per-site Auto-Shred instead. |
| `DeveloperToolsAvailability = 2` | Disables F12 DevTools and Brave's Full-Page Screenshot tool. |
| `SyncDisabled = 1` | Logs out existing Brave Sync chains; left untouched unless you disable Sync yourself. |
| `ChromeVariations = 1` or `2` | Prevents Brave from rolling out privacy/security component configs (`StripImageMetadataV1`, WebGL protections). |
| `NewTabPageLocation` | Silently ignored by Chromium on non-MDM / non-domain-joined Windows machines. |

---

## 2. Layered Ad & Tracker Blocking

### DNS-over-HTTPS
Mullvad discontinued its public free DoH endpoints in November 2026. Built-in options in BraveClean:
- **Control D Free (Ads & Trackers):** `https://freedns.controld.com/p2`
- **AdGuard DNS (Ads & Trackers):** `https://dns.adguard-dns.com/dns-query`
- **Quad9 (Malware Only):** `https://dns.quad9.net/dns-query`
- **Custom Provider:** `-DohProvider Custom -CustomDohUrl "https://..."`

### Brave Shields + Custom Filter Lists
1. Confirm **Use Adblock-Only mode** is **OFF** in `brave://settings/shields`.
2. Set **Trackers & ads blocking** to **Aggressive**.
3. Turn OFF **Allow Facebook logins and embedded posts**, **Allow X embedded tweets**, and **Allow LinkedIn embedded posts**.
4. Import the 3 URLs from [`filters/filter-lists.txt`](../filters/filter-lists.txt) in `brave://settings/shields/filters`.
5. Optional: turn ON **Developer mode** on `brave://settings/shields/filters` to add custom scriptlets from [`filters/custom-rules-and-scriptlets.txt`](../filters/custom-rules-and-scriptlets.txt).

### Manifest V2 Extensions (`brave://settings/extensions/v2`)
Brave maintains native support for key Manifest V2 blockers under `brave://settings/extensions/v2` (such as **uBlock Origin** for dynamic filtering and **NoScript**). If you run uBlock Origin in dynamic medium mode, avoid enabling duplicate annoyance lists in both Shields and uBO.

---

## 3. Tab Isolation & Clean Search
1. **Containers (`brave://settings/braveContent`):** Enable Containers and keep `Google / YouTube`, `Work`, `Banking`, and `General` in isolated containers inside the same window.
2. **Vertical Tabs:** Enabled by default when you check **Enable Vertical Tabs & clean New Tab layout** in the GUI (collapses the left tab rail and hides sponsored New Tab cards).
3. **Clean Google Web Search (`brave://settings/search`):** Add a custom search engine pointing to `https://www.google.com/search?q=%s&udm=14` to skip AI Overviews and shopping modules, or use Brave Search / Startpage / SearXNG.

---

## 4. Optional `brave://flags`
- `brave://flags/#brave-webgl-balanced-fingerprinting-protections` -> **Enabled**
- `brave://flags/#brave-strip-image-metadata-v1` -> **Enabled**
- `brave://flags/#brave-clean-link-js-api` -> **Enabled**
- `brave://flags/#enable-parallel-downloading` -> **Enabled**
- `brave://flags/#brave-containers` -> **Enabled** (if hidden in Settings)
- `brave://flags/#brave-shred` -> **Enabled** (for Auto-Shred site storage cleanup)
