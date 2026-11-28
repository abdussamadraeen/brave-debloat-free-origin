#!/usr/bin/env bash
set -euo pipefail

# BraveClean Enterprise - Linux & macOS installer
# Reads config/policies.json as the single source of truth.
# Supports presets: Origin, Clean (default), Strict (plus aliases OriginCore, Sovereign, Citadel).
# Dry-run by default; pass --apply to write system policies.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MANIFEST="$REPO_ROOT/config/policies.json"
PRESET="Clean"
DOH_PROVIDER="Unmanaged"
CUSTOM_DOH=""
APPLY=0
UNDO=0
STATUS=0
KEEP_SPEEDREADER=0
KEEP_WAYBACK=0
KEEP_TOR=0
OFFICIAL_ORIGIN=0

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]
  --preset <Origin|Clean|Strict>            Preset tier (default: Clean)
  --doh <Unmanaged|AdGuard|ControlD|Quad9|Automatic|Custom>
  --custom-doh <https://...>                Custom DoH template URL
  --official-origin                         Skip 13 keys compiled out in standalone Linux brave-origin
  --keep-speedreader                        Keep Speedreader enabled
  --keep-wayback                            Keep Wayback Machine prompts
  --keep-tor                                Keep Private Window with Tor
  --status                                  Inspect installed Brave policy files
  --apply                                   Write policies (requires sudo/root)
  --undo                                    Remove managed Brave policy file/plist
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --preset) PRESET="$2"; shift 2 ;;
    --doh) DOH_PROVIDER="$2"; shift 2 ;;
    --custom-doh) CUSTOM_DOH="$2"; shift 2 ;;
    --official-origin) OFFICIAL_ORIGIN=1; shift ;;
    --keep-speedreader) KEEP_SPEEDREADER=1; shift ;;
    --keep-wayback) KEEP_WAYBACK=1; shift ;;
    --keep-tor) KEEP_TOR=1; shift ;;
    --apply) APPLY=1; shift ;;
    --undo) UNDO=1; shift ;;
    --status) STATUS=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 1 ;;
  esac
done

OS_NAME="$(uname -s)"
LINUX_POLICY_FILE="/etc/brave/policies/managed/braveclean-enterprise.json"
MAC_PLIST="/Library/Managed Preferences/com.brave.Browser.plist"

if [[ "$STATUS" -eq 1 ]]; then
  if [[ "$OS_NAME" == "Linux" ]]; then
    echo "=== Linux Managed Policy Directory (/etc/brave/policies/managed) ==="
    ls -la /etc/brave/policies/managed 2>/dev/null || echo "  (directory not found)"
    [[ -f "$LINUX_POLICY_FILE" ]] && cat "$LINUX_POLICY_FILE"
  elif [[ "$OS_NAME" == "Darwin" ]]; then
    echo "=== macOS Managed Preferences ==="
    defaults read "$MAC_PLIST" 2>/dev/null || echo "  (not installed)"
  fi
  exit 0
fi

if [[ "$UNDO" -eq 1 ]]; then
  if [[ "$OS_NAME" == "Linux" ]]; then
    if [[ "$APPLY" -eq 1 ]]; then
      [[ $EUID -eq 0 ]] || { echo "Run with sudo to remove $LINUX_POLICY_FILE" >&2; exit 1; }
      rm -f "$LINUX_POLICY_FILE" "/etc/brave/policies/managed/brave-origin-sovereign.json"
      echo "[Removed] $LINUX_POLICY_FILE"
    else
      echo "[Dry-Run] Would remove $LINUX_POLICY_FILE"
    fi
  elif [[ "$OS_NAME" == "Darwin" ]]; then
    if [[ "$APPLY" -eq 1 ]]; then
      [[ $EUID -eq 0 ]] || { echo "Run with sudo to remove $MAC_PLIST" >&2; exit 1; }
      rm -f "$MAC_PLIST"
      killall cfprefsd 2>/dev/null || true
      echo "[Removed] $MAC_PLIST"
    else
      echo "[Dry-Run] Would remove $MAC_PLIST"
    fi
  fi
  exit 0
fi

command -v python3 >/dev/null 2>&1 || { echo "python3 is required to parse config/policies.json" >&2; exit 1; }

GENERATED_JSON="$(python3 - "$MANIFEST" "$OS_NAME" "$PRESET" "$DOH_PROVIDER" "$CUSTOM_DOH" "$KEEP_SPEEDREADER" "$KEEP_WAYBACK" "$KEEP_TOR" "$OFFICIAL_ORIGIN" <<'PYEOF'
import json, sys

manifest_path, os_name, preset, doh, custom_doh, k_sr, k_wb, k_tor, official_origin = sys.argv[1:]
platform = "Linux" if os_name == "Linux" else "macOS"
with open(manifest_path, "r", encoding="utf-8") as f:
    m = json.load(f)

aliases = m.get("presetAliases", {})
def resolve_preset(name):
    if name in m["presets"]:
        return name
    if name in aliases and aliases[name] in m["presets"]:
        return aliases[name]
    sys.exit(f"Error: Unknown preset '{name}'")

preset = resolve_preset(preset)

excluded = set()
if k_sr == "1": excluded.add("BraveSpeedreaderEnabled")
if k_wb == "1": excluded.add("BraveWaybackMachineEnabled")
if k_tor == "1": excluded.add("TorDisabled")
if official_origin == "1":
    excluded.update({
        "BraveRewardsDisabled", "BraveWalletDisabled", "BraveVPNDisabled",
        "BraveAIChatEnabled", "BraveLocalAIEnabled", "BraveNewsDisabled",
        "BraveTalkDisabled", "BravePlaylistEnabled", "BraveWebDiscoveryEnabled",
        "BraveSpeedreaderEnabled", "BraveWaybackMachineEnabled", "TorDisabled",
        "EmailAliasesEnabled"
    })

seen, names = set(), []
def expand(p):
    p = resolve_preset(p)
    if p in seen: return
    seen.add(p)
    for item in m["presets"][p]:
        if item.startswith("@"):
            expand(item[1:])
        elif item not in names:
            names.append(item)

expand(preset)

out = {}
for name in names:
    if name in excluded:
        continue
    d = m["policies"][name]
    if platform not in d["platforms"]:
        continue
    if d["type"] == "Bool":
        out[name] = bool(d["value"])
    elif d["type"] == "Int":
        out[name] = int(d["value"])
    else:
        out[name] = d["value"]

if doh != "Unmanaged":
    if doh == "Custom":
        if not custom_doh.startswith("https://"):
            sys.exit("Error: --custom-doh must start with https://")
        out["DnsOverHttpsMode"] = "secure"
        out["DnsOverHttpsTemplates"] = custom_doh
    else:
        p = m["dohProviders"][doh]
        out["DnsOverHttpsMode"] = p["mode"]
        if p["template"]:
            out["DnsOverHttpsTemplates"] = p["template"]

print(json.dumps(out, indent=2))
PYEOF
)"

if [[ "$APPLY" -eq 0 ]]; then
  echo "=== Dry-Run Preview ($OS_NAME / Preset: $PRESET / DoH: $DOH_PROVIDER / OfficialOrigin: $OFFICIAL_ORIGIN) ==="
  echo "$GENERATED_JSON"
  echo ""
  echo "Nothing written. Re-run with: sudo $0 --preset $PRESET --doh $DOH_PROVIDER $( [[ $OFFICIAL_ORIGIN -eq 1 ]] && echo '--official-origin ' )--apply"
  exit 0
fi

[[ $EUID -eq 0 ]] || { echo "Run with sudo to write system Brave policies." >&2; exit 1; }

if [[ "$OS_NAME" == "Linux" ]]; then
  mkdir -p "$(dirname "$LINUX_POLICY_FILE")"
  printf '%s\n' "$GENERATED_JSON" > "$LINUX_POLICY_FILE"
  chmod 644 "$LINUX_POLICY_FILE"
  echo "[Applied] Wrote $LINUX_POLICY_FILE. Restart Brave and check brave://policy"
elif [[ "$OS_NAME" == "Darwin" ]]; then
  python3 - "$GENERATED_JSON" "$MAC_PLIST" <<'PYEOF'
import json, plistlib, sys
data = json.loads(sys.argv[1])
with open(sys.argv[2], "wb") as f:
    plistlib.dump(data, f)
PYEOF
  chmod 644 "$MAC_PLIST"
  killall cfprefsd 2>/dev/null || true
  echo "[Applied] Wrote $MAC_PLIST. Restart Brave and check brave://policy"
else
  echo "Unsupported OS: $OS_NAME" >&2
  exit 1
fi
