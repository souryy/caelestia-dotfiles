import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.State
import qs.services

Scope {
    id: root

    function applyGameMode(): void {
        Hypr.extras.applyOptions(GlobalConfig.utilities.gameMode.options);
        // Ensure zero compositor waste (HyprGlass off, VFR enabled, inactive dim off, blur/shadows/animations off)
        extraPerfProc.command = [
            "hyprctl", "eval",
            "hl.config({ animations = { enabled = false }, misc = { vfr = true }, decoration = { dim_inactive = false, blur = { enabled = false }, shadow = { enabled = false } } }); if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = false }) end"
        ];
        extraPerfProc.running = true;
        WindowOpacity.apply();
    }

    function syncState(enableDisable: bool): void {
        if (RuntimeState.gameMode) {
            root.applyGameMode();
            if (GlobalConfig.utilities.toasts.gameModeChanged)
                Toaster.toast(Tr.tr("Game mode enabled"), Tr.tr("Paused HyprGlass, shaders, shadows, blur, animations & GPU polling"), "gamepad");
        } else if (enableDisable) {
            Hypr.extras.message("reload");
            WindowOpacity.apply();
            ShaderEffectsConfig.applyHyprglass();
            if (GlobalConfig.utilities.toasts.gameModeChanged)
                Toaster.toast(Tr.tr("Game mode disabled"), Tr.tr("HyprGlass, visual effects and polling restored"), "gamepad");
        } else {
            WindowOpacity.apply();
        }
    }

    Process {
        id: extraPerfProc
    }

    Component.onCompleted: syncState(false)

    Connections {
        function onGameModeChanged(): void {
            root.syncState(true);
        }

        target: RuntimeState
    }

    Connections {
        function onConfigReloaded(): void {
            if (RuntimeState.gameMode)
                root.applyGameMode();
            else
                WindowOpacity.apply();
        }

        target: Hypr
    }

    InternalIpc.Handler {
        function isEnabled(): bool {
            return RuntimeState.gameMode;
        }

        function toggle(): void {
            RuntimeState.gameMode = !RuntimeState.gameMode;
        }

        function enable(): void {
            RuntimeState.gameMode = true;
        }

        function disable(): void {
            RuntimeState.gameMode = false;
        }

        target: "gameMode"
    }
}
