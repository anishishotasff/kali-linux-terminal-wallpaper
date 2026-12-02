#!/usr/bin/env bash
# install.sh — installs the wallpaper command into ~/.local/bin/
#
# Does NOT require root for the core install.
# If you want to install optional dependencies (feh, imagemagick, xfce4-utils),
# the script will offer to install them with 'sudo apt install'; you can skip
# that step if you prefer to install them yourself.

set -euo pipefail

INSTALL_DIR="${HOME}/.local/bin"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WALLPAPER_SCRIPT="${SCRIPT_DIR}/wallpaper"

# ── colour helpers ────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  ✓${NC} $*"; }
warn() { echo -e "${YELLOW}  !${NC} $*"; }
err()  { echo -e "${RED}  ✗${NC} $*" >&2; }
step() { echo -e "\n${GREEN}▶${NC} $*"; }

# ── checks ────────────────────────────────────────────────────────────────────

step "Checking source file…"
if [[ ! -f "$WALLPAPER_SCRIPT" ]]; then
  err "Cannot find wallpaper script at: $WALLPAPER_SCRIPT"
  exit 1
fi
ok "Found wallpaper script"

# ── install binary ────────────────────────────────────────────────────────────

step "Installing to ${INSTALL_DIR}…"
mkdir -p "$INSTALL_DIR"
cp "$WALLPAPER_SCRIPT" "${INSTALL_DIR}/wallpaper"
chmod +x "${INSTALL_DIR}/wallpaper"
ok "Installed ${INSTALL_DIR}/wallpaper"

# ── PATH check ────────────────────────────────────────────────────────────────

step "Checking PATH…"
if echo "$PATH" | grep -q "${INSTALL_DIR}"; then
  ok "${INSTALL_DIR} is already on PATH"
else
  warn "${INSTALL_DIR} is NOT on your PATH"
  echo ""
  echo "  Add one of these lines to your shell config:"
  echo ""
  echo '    ~/.bashrc   →  export PATH="${HOME}/.local/bin:${PATH}"'
  echo '    ~/.zshrc    →  export PATH="${HOME}/.local/bin:${PATH}"'
  echo ""

  # Attempt to auto-add to ~/.bashrc if it exists
  local_rc="${HOME}/.bashrc"
  if [[ -f "$local_rc" ]]; then
    if ! grep -q '\.local/bin' "$local_rc"; then
      echo 'export PATH="${HOME}/.local/bin:${PATH}"' >> "$local_rc"
      ok "Added PATH export to ${local_rc}"
      warn "Run 'source ~/.bashrc' or open a new terminal to apply it"
    else
      ok "${local_rc} already exports ~/.local/bin (may be indirect)"
    fi
  fi
fi

# ── dependency check ──────────────────────────────────────────────────────────

step "Checking optional dependencies…"

MISSING_PKGS=()

check_opt() {
  local cmd="$1" pkg="$2" reason="$3"
  if command -v "$cmd" &>/dev/null; then
    ok "$cmd found"
  else
    warn "$cmd not found — $reason"
    MISSING_PKGS+=("$pkg")
  fi
}

check_opt xrandr       x11-xserver-utils   "needed for monitor detection"
check_opt xfconf-query xfce4-utils         "needed for XFCE wallpaper backend"
check_opt gsettings    libglib2.0-bin      "needed for GNOME wallpaper backend"
check_opt feh          feh                 "fallback wallpaper backend"
check_opt identify     imagemagick         "optional: image resolution detection"

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
  echo ""
  warn "Some optional packages are missing."
  echo "  You can install them with:"
  echo ""
  echo "    sudo apt install ${MISSING_PKGS[*]}"
  echo ""
  read -r -p "  Install them now? [y/N] " answer
  if [[ "${answer,,}" == "y" ]]; then
    # NOTE: This is the only place in the entire project that uses sudo.
    echo "  Running: sudo apt install -y ${MISSING_PKGS[*]}"
    sudo apt install -y "${MISSING_PKGS[@]}"
    ok "Packages installed"
  else
    warn "Skipped — install them manually when needed"
  fi
fi

# ── config init ───────────────────────────────────────────────────────────────

step "Initialising config…"
CONFIG_FILE="${HOME}/.config/wallpaper/config"
if [[ -f "$CONFIG_FILE" ]]; then
  ok "Config already exists: $CONFIG_FILE"
else
  mkdir -p "${HOME}/.config/wallpaper"
  cat > "$CONFIG_FILE" <<'EOF'
# wallpaper tool configuration
# ~/.config/wallpaper/config
#
# DEFAULT_DIR  — default directory used by 'wallpaper random' when none is given
DEFAULT_DIR=

# DEFAULT_STYLE — scaling mode applied when --style is not specified
# Valid values: fill | fit | stretch | center | tile
DEFAULT_STYLE=fill

# INTERVAL — default rotation interval in minutes
INTERVAL=30
EOF
  ok "Config written to $CONFIG_FILE"
fi

# ── bash completion ───────────────────────────────────────────────────────────

step "Installing bash completion…"
COMP_SRC="${SCRIPT_DIR}/completions/wallpaper.bash"
COMP_DIR="${HOME}/.local/share/bash-completion/completions"
if [[ -f "$COMP_SRC" ]]; then
  mkdir -p "$COMP_DIR"
  cp "$COMP_SRC" "${COMP_DIR}/wallpaper"
  ok "Completion installed to ${COMP_DIR}/wallpaper"
  warn "Run 'source ~/.bashrc' or open a new terminal to enable tab-completion"
else
  warn "Completion file not found at $COMP_SRC — skipping"
fi

# ── done ──────────────────────────────────────────────────────────────────────

echo ""
echo -e "${GREEN}Installation complete!${NC}"
echo ""
echo "  Try it:  wallpaper --help"
echo "  Config:  $CONFIG_FILE"
echo ""
