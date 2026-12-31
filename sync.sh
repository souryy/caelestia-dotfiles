#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Checking for any new non-symlinked QML overrides or systemd unit updates..."

# 1. Absorb any newly edited QML files in ~/.config/quickshell/caelestia and convert them to symlinks
if [[ -d "$HOME/.config/quickshell/caelestia" && -d /etc/xdg/quickshell/caelestia ]]; then
    while IFS= read -r -d '' file; do
        [[ -L "$file" ]] && continue
        rel="${file#$HOME/.config/quickshell/caelestia/}"
        upstream="/etc/xdg/quickshell/caelestia/$rel"
        if [[ ! -f "$upstream" ]] || ! cmp -s "$file" "$upstream"; then
            dst="$REPO_DIR/config/quickshell/caelestia/$rel"
            mkdir -p "$(dirname "$dst")"
            cp -a "$file" "$dst"
            rm -f "$file"
            ln -s "$dst" "$file"
            echo "  Absorbed & symlinked: $rel"
        fi
    done < <(find "$HOME/.config/quickshell/caelestia" -type f -print0)
fi

# 2. Refresh root-owned NVIDIA min-clock systemd unit copy
mkdir -p "$REPO_DIR/systemd"
if [[ -f /etc/systemd/system/nvidia-min-clock.service ]]; then
    cp -a /etc/systemd/system/nvidia-min-clock.service "$REPO_DIR/systemd/nvidia-min-clock.service"
fi

echo "Done. Run 'git status' to review changes."
