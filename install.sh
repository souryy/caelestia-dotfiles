#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.cache/caelestia-dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
backed_up=0

backup_if_real() {
    local target="$1"
    if [[ -e "$target" && ! -L "$target" ]]; then
        mkdir -p "$BACKUP_DIR"
        local rel="${target#$HOME/}"
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        mv "$target" "$BACKUP_DIR/$rel"
        backed_up=1
    fi
}

link_dir() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        return 0
    fi
    backup_if_real "$dst"
    rm -f "$dst"
    ln -s "$src" "$dst"
}

link_file() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        return 0
    fi
    backup_if_real "$dst"
    rm -f "$dst"
    ln -s "$src" "$dst"
}

echo "Linking Caelestia live workspace from $REPO_DIR..."

# 1. Directory symlinks (atomic writes inside stay inside the repo)
link_dir "$REPO_DIR/config/caelestia" "$HOME/.config/caelestia"
link_dir "$REPO_DIR/config/xkb" "$HOME/.config/xkb"
link_dir "$REPO_DIR/local/share/persian-zwnj" "$HOME/.local/share/persian-zwnj"

# 2. Quickshell Caelestia override: seed upstream base if missing, then symlink each custom QML file
if [[ ! -d "$HOME/.config/quickshell/caelestia" ]]; then
    if [[ -d /etc/xdg/quickshell/caelestia ]]; then
        mkdir -p "$HOME/.config/quickshell"
        cp -a /etc/xdg/quickshell/caelestia "$HOME/.config/quickshell/caelestia"
    else
        echo "Warning: /etc/xdg/quickshell/caelestia not found. Install caelestia-shell first." >&2
        mkdir -p "$HOME/.config/quickshell/caelestia"
    fi
fi

while IFS= read -r -d '' src_file; do
    rel="${src_file#$REPO_DIR/config/quickshell/caelestia/}"
    dst_file="$HOME/.config/quickshell/caelestia/$rel"
    mkdir -p "$(dirname "$dst_file")"
    if [[ -L "$dst_file" && "$(readlink -f "$dst_file")" == "$(readlink -f "$src_file")" ]]; then
        continue
    fi
    rm -f "$dst_file"
    ln -s "$src_file" "$dst_file"
done < <(find "$REPO_DIR/config/quickshell/caelestia" -type f -print0)

# Convenience read-only upstream link inside workspace (gitignored)
if [[ -d /etc/xdg/quickshell/caelestia && ! -e "$REPO_DIR/upstream-quickshell" ]]; then
    ln -s /etc/xdg/quickshell/caelestia "$REPO_DIR/upstream-quickshell"
fi

# 3. Local scripts (~/.local/bin)
mkdir -p "$HOME/.local/bin"
for bin in hypr-keybinds screenshot-capture caelestia-theme-sync caelestia-clipboard cliphist-store-safe yay; do
    if [[ -f "$REPO_DIR/local/bin/$bin" ]]; then
        chmod +x "$REPO_DIR/local/bin/$bin"
        link_file "$REPO_DIR/local/bin/$bin" "$HOME/.local/bin/$bin"
    fi
done

# 4. Build native C persian-zwnj helper into ~/.local/bin/persian-zwnj
(
    cd "$REPO_DIR/local/share/persian-zwnj"
    wayland-scanner client-header virtual-keyboard-unstable-v1.xml virtual-keyboard-unstable-v1-client-protocol.h
    wayland-scanner private-code virtual-keyboard-unstable-v1.xml virtual-keyboard-unstable-v1-protocol.c
    gcc -O2 -Wall -Wextra persian-zwnj.c virtual-keyboard-unstable-v1-protocol.c \
        -o "$HOME/.local/bin/persian-zwnj" $(pkg-config --cflags --libs wayland-client)
)

# 5. Antigravity live theme plugin manifest
if [[ -f "$REPO_DIR/config/antigravity-theme-plugin/plugin.json" ]]; then
    mkdir -p "$HOME/.gemini/config/plugins/caelestia-theme/themes"
    link_file "$REPO_DIR/config/antigravity-theme-plugin/plugin.json" \
              "$HOME/.gemini/config/plugins/caelestia-theme/plugin.json"
fi

# 6. makepkg.conf
if [[ -f "$REPO_DIR/makepkg.conf" ]]; then
    link_file "$REPO_DIR/makepkg.conf" "$HOME/.makepkg.conf"
fi

echo ""
echo "All Caelestia configs are now symlinked live to $REPO_DIR."
if [[ "$backed_up" -eq 1 ]]; then
    echo "Previous non-symlink files were backed up to: $BACKUP_DIR"
fi
if [[ -f "$REPO_DIR/systemd/nvidia-min-clock.service" ]]; then
    echo "Optional (NVIDIA idle-lag fix, requires sudo):"
    echo "  sudo cp '$REPO_DIR/systemd/nvidia-min-clock.service' /etc/systemd/system/"
    echo "  sudo systemctl daemon-reload && sudo systemctl enable --now nvidia-persistenced nvidia-min-clock.service"
fi
echo "Optional (HyprGlass v1.3.0 Liquid Glass plugin for Hyprland 0.57):"
echo "  git clone --depth 1 --branch v1.3.0 https://github.com/hyprnux/hyprglass.git ~/.local/share/hyprglass && (cd ~/.local/share/hyprglass && make -j\$(nproc) && mkdir -p ~/.local/lib/hyprland && cp -f hyprglass.so ~/.local/lib/hyprland/)"
echo "Then reload Hyprland (hyprctl reload) and restart Caelestia (caelestia shell restart -d)."
