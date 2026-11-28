# Brave Settings & Privacy Trap Audit Checklist

Verified against **Brave v1.100+ (Chromium 158)**. Review these common traps in `brave://settings` alongside applying the system policies.

---

## 1. Critical Traps to Check First

### CRITICAL: `Use Adblock-Only mode` (`brave://settings/shields`)
If you toggle Brave Shields off several times, Brave prompts to enable **Adblock-Only mode** (`brave.shields.adblock_only_mode_enabled` in `Local State`).
In Brave's engine (`ad_block_only_mode_policy_manager.cc`), enabling Adblock-Only mode injects **13 internal policies** (`POLICY_SOURCE_BRAVE`) that silently:
- **Disable Fingerprinting Protection (Farbling)** (`DefaultBraveFingerprintingV2Setting = 1`)
- **Allow Third-Party Cookies** (`BlockThirdPartyCookies = false`)
- **Disable De-AMP, Debouncing, Tracking Query Parameter Stripping (`fbclid`, `gclid`), Global Privacy Control, and Language Fingerprint Reduction** (showing an enterprise/policy badge disabling those controls in `brave://settings/privacy`)
- **Disable Referrer Capping** (`DefaultBraveReferrersSetting = 1`)
- **Lock component filter lists to a stripped subset**, ignoring custom filter list toggles.

**Fix:** Turn **OFF** `Use Adblock-Only mode` in `brave://settings/shields`, or run `Invoke-BraveOrigin.ps1 -FixAdblockOnlyMode -Apply` (or tick **Turn OFF Adblock-Only Mode** in `Brave-Free-Origin.bat`) with Brave closed. If one site breaks, drop Shields **for that site only**.

### HIGH: `WebRTC IP handling policy` (`brave://settings/privacy`)
When left on **Default**, WebRTC STUN/ICE UDP requests expose your real IP / local LAN IP even behind a VPN or proxy.
**Fix:** Enforced to `disable_non_proxied_udp` by our `Sovereign` and `Citadel` presets.

### HIGH: `Containers` (`brave://settings/braveContent`)
Brave 1.92+ includes native tab **Containers**. Keeping Big Tech/social logins (Google/YouTube, Meta) in dedicated containers isolates their cookies and storage from Banking, Work, and everyday browsing inside the same window.

### MEDIUM: Social Embeds (`brave://settings/shields`)
Leaving **Allow Facebook logins and embedded posts** or **Allow X embedded tweets** enabled lets Meta/X load third-party tracking frames on unrelated blogs and news pages. Disable unless explicitly needed.

---

## 2. Settings That Should Stay Clean / Preserved

| Section | Recommended State | Why |
|---|---|---|
| **Brave Sync** | **Keep Enabled (if used)** | Hardcoding `SyncDisabled=1` forces devices off their Sync chain. Our presets preserve Sync. |
| **Do Not Track (DNT)** | **OFF** | DNT is ignored by trackers and adds fingerprint entropy; `BraveGlobalPrivacyControlEnabled=1` (GPC) is the real enforceable signal. |
| **Memory Saver** (`brave://settings/system`) | **ON** | Reclaims RAM from idle tabs (`HighEfficiencyModeEnabled=1`). |
| **Block Microsoft Recall** (Windows) | **ON** | Stops Windows Recall from capturing screenshots of open Brave tabs. |
| **Speedreader** | **User Choice** | Great distraction-free reader; keep enabled via `-KeepSpeedreader` if you use it daily. |
| **Brave News** (`brave.today.opted_in`) | **Disabled via Policy** | Even if hidden on NTP, `opted_in` can remain set; `BraveNewsDisabled=1` stops it at the engine level. |
| **Languages** | **Reduce Language ON** | `BraveReduceLanguageEnabled=1` ensures sites see only your primary language in `Accept-Language`. |
