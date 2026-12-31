-- Omarchy-style keybind & window overrides for Caelestia
return {
    -- Default normal-mode window opacity (Game Mode uses 1.0 via WindowOpacity service)
    windowOpacity              = 0.95,

    -- Workspaces 1..10 are bound via keycodes (code:10..19) in hypr-user.lua
    -- so they work identically on both US and Persian (ir) keyboard layouts.
    kbGoToWs                   = "",
    kbGoToWsGroup              = "",
    kbMoveWinToWs              = "",
    kbMoveWinToWsSilent        = "",
    kbMoveWinToWsGroup         = "",

    -- Workspace cycling (Omarchy)
    kbNextWs                   = { "SUPER + Tab", "SUPER + mouse_down", "CTRL + SUPER + Right", "SUPER + Page_Down" },
    kbPrevWs                   = { "SUPER + SHIFT + Tab", "SUPER + mouse_up", "CTRL + SUPER + Left", "SUPER + Page_Up" },
    kbMoveWinToWsSpecial       = { "SUPER + ALT + S", "CTRL + SUPER + SHIFT + Up" },

    -- Window actions (Omarchy)
    kbCloseWindow              = "SUPER + W",
    kbToggleWindowFloating     = "SUPER + T",
    kbWindowFullscreen         = "SUPER + F",
    kbWindowBorderedFullscreen = "SUPER + ALT + F",
    kbPinWindow                = "SUPER + ALT + P", -- frees SUPER + P for pseudo
    kbWindowDecreaseWidth      = "SUPER + code:20", -- '-' key, layout-independent; frees SUPER + ALT + arrows
    kbWindowIncreaseWidth      = "SUPER + code:21", -- '=' key, layout-independent
    kbWindowDecreaseHeight     = "SUPER + SHIFT + code:20",
    kbWindowIncreaseHeight     = "SUPER + SHIFT + code:21",

    -- Window groups (Omarchy)
    kbToggleGroup              = "SUPER + G",
    kbUngroup                  = "SUPER + ALT + G",
    kbWindowGroupCycleNext     = "SUPER + ALT + Tab",
    kbWindowGroupCyclePrev     = "SUPER + ALT + SHIFT + Tab",

    -- Apps (Omarchy)
    kbTerminal                 = "SUPER + Return",
    kbBrowser                  = { "SUPER + SHIFT + B", "SUPER + SHIFT + Return" },
    kbFileExplorer             = "SUPER + SHIFT + F",
    kbAudioSettings            = "SUPER + CTRL + A",
    kbSystemMonitorWs          = "SUPER + CTRL + T", -- removed CTRL+SHIFT+Escape so wtype ZWNJ never triggers btop
    kbCommunicationWs          = "SUPER + ALT + D", -- frees SUPER + D for Dashboard

    -- Launcher & Caelestia panels (Omarchy)
    kbLauncher                 = "SUPER + Space",
    kbSession                  = { "SUPER + Escape", "CTRL + ALT + Delete" },
    kbLock                     = { "SUPER + CTRL + L", "SUPER + L" },
    kbShowSidebar              = "SUPER + N",
    kbShowPanels               = "SUPER + ALT + K", -- frees SUPER + K for keybinds cheatsheet

    -- Screenshots & utilities (Print & Shift+Print handled in hypr-user.lua via screenshot-capture)
    kbScreenshot               = "",
    kbScreenshotRegion         = "SUPER + SHIFT + S",
    kbColorPicker              = "SUPER + Print", -- frees SUPER + SHIFT + C for Utilities

    -- Native Caelestia clipboard history (SUPER + V handled in hypr-user.lua)
    kbClipboard                = "",
}
