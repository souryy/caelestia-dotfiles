#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Syncing live configs into $REPO_DIR..."

# 1. ~/.config/caelestia
mkdir -p "$REPO_DIR/config/caelestia"
for f in config.json dots.json hypr-user.lua hypr-vars.lua shell.json window-opacity.json system-usage.json theme-sync.json; do
    if [[ -f "$HOME/.config/caelestia/$f" ]]; then
        cp -a "$HOME/.config/caelestia/$f" "$REPO_DIR/config/caelestia/$f"
    fi
done
if [[ -d "$HOME/.config/caelestia/monitors" ]]; then
    mkdir -p "$REPO_DIR/config/caelestia/monitors"
    cp -a "$HOME/.config/caelestia/monitors/." "$REPO_DIR/config/caelestia/monitors/"
fi

# 2. Custom/modified QML overrides in ~/.config/quickshell/caelestia vs /etc/xdg/quickshell/caelestia
rm -rf "$REPO_DIR/config/quickshell/caelestia"
mkdir -p "$REPO_DIR/config/quickshell/caelestia"
if [[ -d "$HOME/.config/quickshell/caelestia" && -d /etc/xdg/quickshell/caelestia ]]; then
    while IFS= read -r -d '' file; do
        rel="${file#$HOME/.config/quickshell/caelestia/}"
        upstream="/etc/xdg/quickshell/caelestia/$rel"
        if [[ ! -f "$upstream" ]] || ! cmp -s "$file" "$upstream"; then
            mkdir -p "$REPO_DIR/config/quickshell/caelestia/$(dirname "$rel")"
            cp -a "$file" "$REPO_DIR/config/quickshell/caelestia/$rel"
        fi
    done < <(find "$HOME/.config/quickshell/caelestia" -type f -print0)
fi

# 3. Persian XKB layout
mkdir -p "$REPO_DIR/config/xkb/symbols" "$REPO_DIR/config/xkb/types"
[[ -f "$HOME/.config/xkb/symbols/ir" ]] && cp -a "$HOME/.config/xkb/symbols/ir" "$REPO_DIR/config/xkb/symbols/ir"
[[ -f "$HOME/.config/xkb/types/complete" ]] && cp -a "$HOME/.config/xkb/types/complete" "$REPO_DIR/config/xkb/types/complete"

# 4. Local scripts & persian-zwnj source
mkdir -p "$REPO_DIR/local/bin" "$REPO_DIR/local/share/persian-zwnj"
[[ -f "$HOME/.local/bin/hypr-keybinds" ]] && cp -a "$HOME/.local/bin/hypr-keybinds" "$REPO_DIR/local/bin/hypr-keybinds"
[[ -f "$HOME/.local/bin/screenshot-capture" ]] && cp -a "$HOME/.local/bin/screenshot-capture" "$REPO_DIR/local/bin/screenshot-capture"
[[ -f "$HOME/.local/bin/caelestia-theme-sync" ]] && cp -a "$HOME/.local/bin/caelestia-theme-sync" "$REPO_DIR/local/bin/caelestia-theme-sync"
[[ -f "$HOME/.local/bin/yay" ]] && cp -a "$HOME/.local/bin/yay" "$REPO_DIR/local/bin/yay"
[[ -f "$HOME/.local/share/persian-zwnj/persian-zwnj.c" ]] && cp -a "$HOME/.local/share/persian-zwnj/persian-zwnj.c" "$REPO_DIR/local/share/persian-zwnj/persian-zwnj.c"
[[ -f "$HOME/.local/share/persian-zwnj/virtual-keyboard-unstable-v1.xml" ]] && cp -a "$HOME/.local/share/persian-zwnj/virtual-keyboard-unstable-v1.xml" "$REPO_DIR/local/share/persian-zwnj/virtual-keyboard-unstable-v1.xml"

# 5. makepkg.conf
[[ -f "$HOME/.makepkg.conf" ]] && cp -a "$HOME/.makepkg.conf" "$REPO_DIR/makepkg.conf"

# 6. Antigravity live theme plugin
mkdir -p "$REPO_DIR/config/antigravity-theme-plugin"
[[ -f "$HOME/.gemini/config/plugins/caelestia-theme/plugin.json" ]] && \
    cp -a "$HOME/.gemini/config/plugins/caelestia-theme/plugin.json" "$REPO_DIR/config/antigravity-theme-plugin/plugin.json"

# 7. NVIDIA min-clock systemd unit
mkdir -p "$REPO_DIR/systemd"
if [[ -f /etc/systemd/system/nvidia-min-clock.service ]]; then
    cp -a /etc/systemd/system/nvidia-min-clock.service "$REPO_DIR/systemd/nvidia-min-clock.service"
fi

echo "Sync complete. Run 'git status' to review changes."
