#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Installing Caelestia dotfiles from $REPO_DIR..."

# 1. ~/.config/caelestia
mkdir -p "$HOME/.config/caelestia"
cp -a "$REPO_DIR/config/caelestia/." "$HOME/.config/caelestia/"

# 2. Quickshell Caelestia override (copy upstream base if missing, then overlay custom QML)
if [[ ! -d "$HOME/.config/quickshell/caelestia" ]]; then
    if [[ -d /etc/xdg/quickshell/caelestia ]]; then
        mkdir -p "$HOME/.config/quickshell"
        cp -a /etc/xdg/quickshell/caelestia "$HOME/.config/quickshell/caelestia"
    else
        echo "Warning: /etc/xdg/quickshell/caelestia not found. Install caelestia-shell first." >&2
    fi
fi
mkdir -p "$HOME/.config/quickshell/caelestia"
cp -a "$REPO_DIR/config/quickshell/caelestia/." "$HOME/.config/quickshell/caelestia/"

# 3. Persian XKB layout
mkdir -p "$HOME/.config/xkb/symbols" "$HOME/.config/xkb/types"
cp -a "$REPO_DIR/config/xkb/." "$HOME/.config/xkb/"

# 4. Local scripts
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/persian-zwnj"
cp -a "$REPO_DIR/local/bin/." "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/hypr-keybinds" "$HOME/.local/bin/screenshot-capture" "$HOME/.local/bin/caelestia-theme-sync" "$HOME/.local/bin/yay"

# 5. Build native C persian-zwnj helper
cp -a "$REPO_DIR/local/share/persian-zwnj/." "$HOME/.local/share/persian-zwnj/"
(
    cd "$HOME/.local/share/persian-zwnj"
    wayland-scanner client-header virtual-keyboard-unstable-v1.xml virtual-keyboard-unstable-v1-client-protocol.h
    wayland-scanner private-code virtual-keyboard-unstable-v1.xml virtual-keyboard-unstable-v1-protocol.c
    gcc -O2 -Wall -Wextra persian-zwnj.c virtual-keyboard-unstable-v1-protocol.c \
        -o "$HOME/.local/bin/persian-zwnj" $(pkg-config --cflags --libs wayland-client)
)

# 6. Antigravity live theme plugin
if [[ -f "$REPO_DIR/config/antigravity-theme-plugin/plugin.json" ]]; then
    mkdir -p "$HOME/.gemini/config/plugins/caelestia-theme/themes"
    cp -a "$REPO_DIR/config/antigravity-theme-plugin/plugin.json" "$HOME/.gemini/config/plugins/caelestia-theme/plugin.json"
fi

# 7. makepkg.conf
[[ -f "$REPO_DIR/makepkg.conf" ]] && cp -a "$REPO_DIR/makepkg.conf" "$HOME/.makepkg.conf"

echo ""
echo "User configs installed."
if [[ -f "$REPO_DIR/systemd/nvidia-min-clock.service" ]]; then
    echo "Optional (NVIDIA idle-lag fix, requires sudo):"
    echo "  sudo cp '$REPO_DIR/systemd/nvidia-min-clock.service' /etc/systemd/system/"
    echo "  sudo systemctl daemon-reload && sudo systemctl enable --now nvidia-persistenced nvidia-min-clock.service"
fi
echo "Then reload Hyprland (hyprctl reload) and restart Caelestia (caelestia shell restart -d)."
