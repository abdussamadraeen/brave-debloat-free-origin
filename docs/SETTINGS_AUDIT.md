# Brave Settings & Privacy Trap Audit

Verified against Brave `1.100.59` (Chromium `158`). Check these settings alongside the system policies.

---

## 1. Common Privacy Traps

### Critical: `Use Adblock-Only mode` (`brave://settings/shields`)
If you toggle Brave Shields off on several sites, Brave prompts to switch to **Adblock-Only mode** (`brave.shields.adblock_only_mode_enabled` in `Local State`). When enabled, Brave internally overrides privacy settings and turns off:
- Fingerprinting protection (`DefaultBraveFingerprintingV2Setting = 1`)
- Third-party cookie blocking (`BlockThirdPartyCookies = false`)
- De-AMP, Debouncing, query-parameter stripping (`fbclid`, `gclid`), Global Privacy Control, and language fingerprint reduction
- Referrer capping (`DefaultBraveReferrersSetting = 1`)

**Fix:** Keep **Keep Adblock-Only mode turned OFF** checked in the GUI (default), or pass `-FixAdblockOnlyMode -Apply` with Brave closed. If one specific website breaks, disable Shields only on that site instead of globally.

### High: `WebRTC IP handling policy` (`brave://settings/privacy`)
Left on **Default**, WebRTC UDP/ICE checks can expose your real IP or local LAN address behind a VPN. `Clean` and `Strict` enforce `disable_non_proxied_udp`.

### High: Tab Isolation (`brave://settings/braveContent`)
Turn ON **Containers** to keep Big Tech or social logins isolated from banking and work tabs inside one window.

### Medium: Social Login & Embeds (`brave://settings/shields`)
Turn OFF **Allow Facebook logins and embedded posts** and **Allow X embedded tweets** so third-party embeds do not run trackers across unrelated websites.

---

## 2. Settings Left Intact or Managed Safely

| Setting | State | Notes |
|---|---|---|
| **Brave Sync** | Kept available | `SyncDisabled` is not set so existing Sync chains stay intact. |
| **Do Not Track (DNT)** | OFF | Adds browser uniqueness without blocking trackers; `BraveGlobalPrivacyControlEnabled = 1` handles legal opt-out signals instead. |
| **Memory Saver** (`brave://settings/system`) | ON (`HighEfficiencyModeEnabled = 1`) | Suspends inactive tabs to free RAM. |
| **Microsoft Recall Protection** (Windows) | ON | Stops Recall snapshots of Brave tabs when using Windows Recall-enabled hardware. |
| **Speedreader** | Optional (kept ON by default in GUI) | Disable in Quick Setup if you never use Reader view. |
| **Brave News** | OFF (`BraveNewsDisabled = 1` + `brave.today.opted_in = false`) | Disabled at both policy and preference layers. |
| **Language Fingerprinting** | ON (`BraveReduceLanguageEnabled = 1`) | Exposes only your primary language in `Accept-Language`. |
