# Caelestia + Hyprland (Arch Linux) Dotfiles

Live **symlink-backed single workspace** and personal configuration for **Arch Linux + Hyprland (Lua 0.57+) + Caelestia Shell**.

Open this directory directly as your workspace — editing any file here updates the live system immediately (no copying step required).

## Live Symlink Map
- `config/caelestia/` ← `~/.config/caelestia` (`config.json`, `shell.json`, `hypr-vars.lua`, `hypr-user.lua`, `window-opacity.json`, `system-usage.json`, `theme-sync.json`, `dots.json`, `monitors/`)
- `config/quickshell/caelestia/` ← file symlinks overlaid into `~/.config/quickshell/caelestia/`:
  - Dedicated Keybinds launcher list (`KeybindList.qml`, `KeybindItem.qml`, `Keybinds.qml`, `ContentList.qml`, `Content.qml`, `Wrapper.qml`, `Shortcuts.qml`)
  - 50ms live color scheme preview in Launcher (`AppList.qml`)
  - Taskbar CPU/GPU/RAM/Temp/Storage/Network widget (`SystemUsage.qml`, `SystemUsageConfig.qml`, `Bar.qml`, `BarSystemUsage.qml`, `TaskbarPanel.qml`, `PageCompRegistry.qml`)
  - Shell transparency/blur fixes + Wallpaper & Style collapsible Advanced settings (`ContentWindow.qml`, `BlurController.qml`, `WindowOpacity.qml`, `GameMode.qml`, `WallpaperAndStyle.qml`, `SliderRow.qml`)
  - Live GPU utilization shared by the bar and dashboard, including in Game Mode
  - Instant cross-app theme sync daemon (`ThemeSync.qml`, `ThemeSyncConfig.qml`, `shell.qml`)
- `upstream-quickshell` (gitignored) → read-only link to `/etc/xdg/quickshell/caelestia` for inspecting unmodified upstream QML files directly in this workspace
- `config/xkb/` ← `~/.config/xkb` (Persian Windows layout + `PERSIAN_CTRL_SHIFT`)
- `local/bin/` ← `~/.local/bin/{caelestia-theme-sync,hypr-keybinds,screenshot-capture,yay}`
- `local/share/persian-zwnj/` ← `~/.local/share/persian-zwnj` (native C Wayland `persian-zwnj`, compiled to `~/.local/bin/persian-zwnj`)
- `config/antigravity-theme-plugin/plugin.json` ← `~/.gemini/config/plugins/caelestia-theme/plugin.json`
- `makepkg.conf` ← `~/.makepkg.conf`
- `systemd/nvidia-min-clock.service` — reference copy of `/etc/systemd/system/nvidia-min-clock.service`

## Usage

### Apply symlinks & build on a fresh Arch + Caelestia install
```bash
./install.sh
```

### Absorb any newly edited QML file from `~/.config/quickshell/caelestia`
```bash
./sync.sh
git status
```

### Persian keyboard search
App search also checks the English keys corresponding to Persian input.
For example, `زخیثط` finds Codex and `شدفهلقشرهفغ` finds Antigravity.
Direct matches come first. The same layout fallback works in clipboard,
keybind, action, scheme and emoji searches. Up to six uninstalled packages
from the local pacman database appear after apps. Selecting one opens the
Arch package search page without installing anything. The package list
refreshes when the shell restarts.

### Updating Caelestia
Run `./sync.sh` after upgrading the shell. Both scripts require Python 3.11+
and track package file hashes in `$XDG_STATE_HOME/caelestia-dotfiles/base.json`
(defaulting to `~/.local/state/caelestia-dotfiles/base.json`). Unmodified files
follow package updates. Review reported conflicts and unknown pre-existing
differences manually. To keep an unverified file as an override, copy it to
the corresponding repository path and run `./install.sh`. Installation backs
up differing files it replaces under `~/.cache/caelestia-dotfiles-backup-*`.
Restart an unlocked shell with `caelestia shell restart -d` to load QML changes.
