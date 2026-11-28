#!/usr/bin/env bash
set -euo pipefail

# 1-Line Linux & macOS Installer for BraveClean Enterprise (Brave Debloat & Free Brave Origin).
# Compatible with macOS Bash 3.2+ and Linux Bash.

REPO_ZIP="https://github.com/abdussamadraeen/brave-debloat-free-origin/archive/refs/heads/main.tar.gz"
INSTALL_DIR="${HOME}/.local/share/braveclean-enterprise"
if [[ $EUID -eq 0 && -n "${SUDO_USER:-}" ]]; then
  USER_HOME="$(eval echo "~$SUDO_USER")"
  INSTALL_DIR="$USER_HOME/.local/share/braveclean-enterprise"
fi

command -v curl >/dev/null 2>&1 || { echo "Error: curl is required." >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "Error: tar is required." >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "Error: python3 is required." >&2; exit 1; }

echo "[1/3] Downloading BraveClean Enterprise..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fsSL "$REPO_ZIP" | tar -xz -C "$TMP_DIR"
SRC_DIR="$(find "$TMP_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)"

mkdir -p "$INSTALL_DIR"
cp -Rp "$SRC_DIR"/. "$INSTALL_DIR"/
chmod +x "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh"

OS_NAME="$(uname -s)"
ORIGIN_FLAG=""
if [[ "$OS_NAME" == "Linux" ]]; then
  HAS_ORIGIN=0
  HAS_REGULAR=0
  if [[ -x /opt/brave.com/brave-origin/brave || -x /opt/brave-origin-bin/brave ]] || command -v brave-origin >/dev/null 2>&1; then
    HAS_ORIGIN=1
  fi
  if [[ -x /opt/brave.com/brave/brave ]] || command -v brave-browser >/dev/null 2>&1; then
    HAS_REGULAR=1
  fi
  if [[ "$HAS_ORIGIN" -eq 1 && "$HAS_REGULAR" -eq 0 ]]; then
    echo "[Detected] Standalone Free Linux Brave Origin -> enabling --official-origin automatically."
    ORIGIN_FLAG="--official-origin"
  fi
fi

echo "[2/3] Running installer for $OS_NAME..."
if [[ -n "$ORIGIN_FLAG" ]]; then
  if [[ $# -gt 0 ]]; then
    "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Clean --doh ControlD "$ORIGIN_FLAG" "$@"
  else
    "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Clean --doh ControlD "$ORIGIN_FLAG"
  fi
else
  if [[ $# -gt 0 ]]; then
    "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Clean --doh ControlD "$@"
  else
    "$INSTALL_DIR/scripts/unix/apply-brave-origin.sh" --preset Clean --doh ControlD
  fi
fi

echo "[3/3] Files saved at: $INSTALL_DIR"
echo "      Next inside Brave: check brave://policy, and paste $INSTALL_DIR/filters/filter-lists.txt into brave://settings/shields/filters"
