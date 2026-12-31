-- Personal & hardware-specific Hyprland overrides (loaded at end of Caelestia hyprland.lua)

-- Monitors
hl.monitor({ output = "eDP-1", disabled = true, scale = 1.25 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@75", position = "0x0", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Hybrid Intel + NVIDIA (Turing TU117M)
hl.env("NVD_BACKEND", "direct")
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Input, cursor, and XWayland overrides
hl.config({
  input = {
    kb_layout = "us,ir",
    kb_options = "grp:alt_shift_toggle",
    repeat_rate = 50,
    repeat_delay = 300,
    numlock_by_default = true,
    sensitivity = -0.26,
    accel_profile = "flat",
    natural_scroll = false,
    scroll_factor = 1.00,
    touchpad = {
      natural_scroll = false,
      scroll_factor = 0.50,
      disable_while_typing = false,
      tap_to_click = true,
      clickfinger_behavior = true,
      drag_3fg = 1,
    },
  },
  cursor = {
    -- Prevent Aquamarine cross-GPU cursor blit crashes on hybrid Intel + NVIDIA
    no_hardware_cursors = 1,
  },
  xwayland = {
    force_zero_scaling = true,
  },
})

-- Personal autostart apps
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm-app -- udiskie --automount --no-notify --no-tray")
  hl.exec_cmd("uwsm-app -- clash-verge")
  -- Replace plain text cliphist watcher with password-manager-aware wrapper
  hl.exec_cmd("sh -c 'sleep 1; pkill -f \"[w]l-paste --type text --watch cliphist store\" 2>/dev/null; exec wl-paste --type text --watch /home/soury/.local/bin/cliphist-store-safe'")
end)

-- Omarchy extra keybindings
local fn = require("utils.functions")

-- Workspaces 1..10 via physical keycodes (works on both US and Persian layouts)
for i = 1, 10 do
  local key = "code:" .. tostring(i + 9)
  hl.bind("SUPER + " .. key, fn.wsaction("focus", "", i))
  hl.bind("SUPER + SHIFT + " .. key, fn.wsaction("move", "", i))
  hl.bind("SUPER + SHIFT + ALT + " .. key, fn.wsaction("move_silent", "", i))
  hl.bind("CTRL + SUPER + " .. key, fn.wsaction("focus", "group", i))
  hl.bind("CTRL + SUPER + ALT + " .. key, fn.wsaction("move", "group", i))
end

-- Previous workspace
hl.bind("SUPER + CTRL + Tab", hl.dsp.focus({ workspace = "previous" }))

-- Window layout extras (Omarchy)
hl.bind("SUPER + J", hl.dsp.layout("togglesplit"))
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + CTRL + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" }))

-- Window groups & monitor navigation (Omarchy)
hl.bind("SUPER + ALT + Left", hl.dsp.window.move({ into_group = "l" }))
hl.bind("SUPER + ALT + Right", hl.dsp.window.move({ into_group = "r" }))
hl.bind("SUPER + ALT + Up", hl.dsp.window.move({ into_group = "u" }))
hl.bind("SUPER + ALT + Down", hl.dsp.window.move({ into_group = "d" }))

hl.bind("SUPER + SHIFT + ALT + Left", hl.dsp.workspace.move({ monitor = "l" }))
hl.bind("SUPER + SHIFT + ALT + Right", hl.dsp.workspace.move({ monitor = "r" }))
hl.bind("SUPER + SHIFT + ALT + Up", hl.dsp.workspace.move({ monitor = "u" }))
hl.bind("SUPER + SHIFT + ALT + Down", hl.dsp.workspace.move({ monitor = "d" }))

hl.bind("CTRL + ALT + Tab", hl.dsp.focus({ monitor = "+1" }))
hl.bind("CTRL + ALT + SHIFT + Tab", hl.dsp.focus({ monitor = "-1" }))

-- Caelestia panels mapped to Omarchy shortcuts
hl.bind("SUPER + D", hl.dsp.global("caelestia:dashboard"))
hl.bind("SUPER + SHIFT + C", hl.dsp.global("caelestia:utilities"))

-- Native Caelestia Launcher in keybinds & clipboard modes
hl.bind("SUPER + K", hl.dsp.global("caelestia:keybinds"))
hl.bind("SUPER + slash", hl.dsp.global("caelestia:keybinds"))
hl.bind("SUPER + V", hl.dsp.global("caelestia:clipboard"))

-- Windows-style screenshots (save to ~/Pictures/Screenshots + copy to clipboard)
hl.bind("Print", hl.dsp.exec_cmd("/home/soury/.local/bin/screenshot-capture region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("/home/soury/.local/bin/screenshot-capture screen"))

-- Reliable ZWNJ (نیم‌فاصله) in Electron/Wayland apps on Persian layout
hl.bind("CTRL + SHIFT + code:11", hl.dsp.exec_cmd("/home/soury/.local/bin/persian-zwnj"))

-- Classless/titleless popups (e.g. tooltips): never steal focus (caelestia#551)
hl.window_rule({ match = { class = "^$", title = "^$" }, no_focus = true, no_initial_focus = true })

-- Keep browsers opaque when watching YouTube or Picture-in-Picture (caelestia#507 + Helium)
hl.window_rule({
  match = {
    class = "(?i)(helium|firefox|brave-browser|chromium|google-chrome|zen|microsoft-edge|vivaldi).*",
    title = ".*(YouTube|Picture(-| )in(-| )[Pp]icture).*",
  },
  opaque = true,
  opacity = "1.0 override",
})

-- Floating updater terminal launched from Nexus System Updates
hl.window_rule({
  match = { class = "caelestia-updater" },
  float = true,
  size = "(monitor_w*0.58) (monitor_h*0.62)",
  center = true,
})

-- HyprGlass: compositor-native Liquid Glass (refraction, lens edge, chromatic aberration)
local hyprglass_so = os.getenv("HOME") .. "/.local/lib/hyprland/hyprglass.so"
local hg_file = io.open(hyprglass_so, "r")
if hg_file then
  hg_file:close()
  hl.plugin.load(hyprglass_so)
end

if hl.plugin.hyprglass then
  local hg = hl.plugin.hyprglass

  -- Rich Liquid Glass preset for Caelestia bar, dashboard, launcher, sidebar & popouts
  hg.preset("caelestia", {
    blur_strength = 1.6,
    blur_iterations = 2,
    refraction_strength = 0.55,
    refraction_spread = 0.65,
    chromatic_aberration = 0.35,
    lens_distortion = 0.22,
    fresnel_strength = 0.55,
    specular_strength = 0.75,
    bevel_strength = 0.35,
    bevel_size = 3.5,
    edge_thickness_px = 10.0,
    edge_height = 14.0,
    glass_opacity = 0.90,
    dark = {
      brightness = 0.86,
      contrast = 0.94,
      saturation = 0.92,
      adaptive_dim = 0.22,
    },
    light = {
      brightness = 1.08,
      contrast = 0.95,
      saturation = 0.95,
      adaptive_boost = 0.20,
    },
  })

  -- Subtle crisp glass preset for regular translucent windows (preserves text sharpness)
  hg.preset("window", {
    blur_strength = 1.3,
    blur_iterations = 2,
    refraction_strength = 0.22,
    refraction_spread = 0.35,
    chromatic_aberration = 0.14,
    lens_distortion = 0.10,
    fresnel_strength = 0.32,
    specular_strength = 0.45,
    bevel_strength = 0.20,
    bevel_size = 2.5,
    edge_thickness_px = 8.0,
    edge_height = 8.0,
    glass_opacity = 0.94,
    dark = {
      brightness = 0.90,
      contrast = 0.96,
      saturation = 0.95,
      adaptive_dim = 0.15,
    },
    light = {
      brightness = 1.04,
      contrast = 0.96,
      saturation = 0.96,
      adaptive_boost = 0.12,
    },
  })

  hg.config({
    enabled = true,
    manage_window_blur = true,
    skip_opaque_windows = true,
    blur_fold = true,
    default_theme = "dark",
    default_preset = "window",
    layers = { enabled = true },
    events = { geometry = false },
  })

  hg.layer("caelestia-drawers", { preset = "caelestia", mask_threshold = 0.05 })
  hg.layer("quickshell", { preset = "caelestia", mask_threshold = 0.05 })
end
