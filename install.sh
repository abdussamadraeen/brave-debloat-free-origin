#!/usr/bin/env bash
set -euo pipefail

# 1-Line Linux & macOS Installer for Brave Debloat & Free Brave Origin.
# Auto-detects OS and detects if standalone free Linux Brave Origin is installed.
# Preview by default:
#   curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | bash
# Apply everything at once:
#   curl -fsSL https://raw.githubusercontent.com/abdussamadraeen/brave-debloat-free-origin/main/install.sh | sudo bash -s -- --apply

REPO_ZIP="https://github.com/abdussamadraeen/brave-debloat-free-origin/archive/refs/heads/main.tar.gz"
INSTALL_DIR="${HOME}/.local/share/brave-debloat-free-origin"
if [[ $EUID -eq 0 && -n "${SUDO_USER:-}" ]]; then
  USER_HOME="$(eval echo "~$SUDO_USER")"
  INSTALL_DIR="$USER_HOME/.local/share/brave-debloat-free-origin"
fi

echo "[1/3] Downloading Brave Debloat & Free Brave Origin..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fsSL "$REPO_ZIP" | tar -xz -C "$TMP_DIR"
SRC_DIR="$(find "$TMP_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)"

mkdir -p "$INSTALL_DIR"
cp -a "$SRC_DIR"/. "$INSTALL_DIR"/
chmod +x "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh"

OS_NAME="$(uname -s)"
EXTRA_FLAGS=()
if [[ "$OS_NAME" == "Linux" ]]; then
  HAS_ORIGIN=0
  HAS_REGULAR=0
  [[ -x /opt/brave.com/brave-origin/brave || -x /opt/brave-origin-bin/brave ]] || command -v brave-origin >/dev/null 2>&1 && HAS_ORIGIN=1 || true
  [[ -x /opt/brave.com/brave/brave ]] || command -v brave-browser >/dev/null 2>&1 && HAS_REGULAR=1 || true
  if [[ "$HAS_ORIGIN" -eq 1 && "$HAS_REGULAR" -eq 0 ]]; then
    echo "[Detected] Standalone Free Linux Brave Origin -> enabling --official-origin automatically."
    EXTRA_FLAGS+=("--official-origin")
  fi
fi

echo "[2/3] Running installer for $OS_NAME..."
if [[ $# -eq 0 ]]; then
  "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Sovereign --doh ControlD "${EXTRA_FLAGS[@]}"
else
  "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Sovereign --doh ControlD "${EXTRA_FLAGS[@]}" "$@"
fi

echo "[3/3] Files saved at: $INSTALL_DIR"
echo "      Next inside Brave: check brave://policy, and paste $INSTALL_DIR/filters/filter-lists.txt into brave://settings/shields/filters"
