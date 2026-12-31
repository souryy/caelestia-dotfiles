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
  - Clock-normalized NVIDIA GPU % in Dashboard (`Performance.qml`)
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
