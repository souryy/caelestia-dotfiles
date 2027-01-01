#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Checking for any new non-symlinked QML overrides or systemd unit updates..."

python3 "$REPO_DIR/quickshell_overlay.py" sync

# 2. Refresh root-owned NVIDIA min-clock systemd unit copy
mkdir -p "$REPO_DIR/systemd"
if [[ -f /etc/systemd/system/nvidia-min-clock.service ]]; then
    cp -a /etc/systemd/system/nvidia-min-clock.service "$REPO_DIR/systemd/nvidia-min-clock.service"
fi

echo "Done. Run 'git status' to review changes."
