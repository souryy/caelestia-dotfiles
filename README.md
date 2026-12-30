# Caelestia + Hyprland (Arch Linux) Dotfiles

Personal configuration and QML overrides for **Arch Linux + Hyprland (Lua 0.57+) + Caelestia Shell**.

## What Is Tracked
- `config/caelestia/`: `config.json`, `shell.json`, `hypr-vars.lua`, `hypr-user.lua`, `dots.json`, `monitors/`
- `config/quickshell/caelestia/`: Only the custom/modified QML files overlaid on `/etc/xdg/quickshell/caelestia`:
  - Dedicated Keybinds launcher list (`KeybindList.qml`, `KeybindItem.qml`, `Keybinds.qml`, `ContentList.qml`, `Content.qml`, `Wrapper.qml`, `Shortcuts.qml`)
  - 1-second live color scheme preview in Launcher (`AppList.qml`)
  - Bar CPU/RAM pill (`SystemUsage.qml`, `Bar.qml`) opening Dashboard Performance tab, with 24h clock below battery
  - Clock-normalized NVIDIA GPU usage in Dashboard (`Performance.qml`)
- `config/xkb/`: Persian (Windows) layout (`symbols/ir`, `types/complete`)
- `local/bin/`: `hypr-keybinds`, `yay` (SOCKS5 proxy wrapper)
- `local/share/persian-zwnj/`: Native C Wayland `persian-zwnj` source (rebuilt by `install.sh`)
- `systemd/nvidia-min-clock.service`: NVIDIA P5 clock floor unit
- `makepkg.conf`: Parallel AUR build flags

## Usage

### Pull live changes into this repo
```bash
./sync.sh
git status
git add -A && git commit -m "Update configs"
```

### Restore after a fresh Arch + Caelestia install
```bash
./install.sh
```
