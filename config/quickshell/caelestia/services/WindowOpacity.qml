pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.State

Singleton {
    id: root

    readonly property string configPath: "/home/soury/.config/caelestia/window-opacity.json"
    property real normalOpacity: 0.95
    property real gameModeOpacity: 1.0

    function clampOpacity(v: real): real {
        return Math.round(Math.min(1.0, Math.max(0.5, v)) * 100) / 100;
    }

    function setNormalOpacity(v: real): void {
        const next = clampOpacity(v);
        if (Math.abs(next - normalOpacity) < 0.001)
            return;
        normalOpacity = next;
        save();
        if (!RuntimeState.gameMode)
            apply();
    }

    function setGameModeOpacity(v: real): void {
        const next = clampOpacity(v);
        if (Math.abs(next - gameModeOpacity) < 0.001)
            return;
        gameModeOpacity = next;
        save();
        if (RuntimeState.gameMode)
            apply();
    }

    function save(): void {
        const payload = JSON.stringify({
            normal: normalOpacity,
            gameMode: gameModeOpacity
        }, null, 2) + "\n";
        saveProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "--", payload, configPath];
        saveProc.running = true;
    }

    function apply(): void {
        applyTimer.restart();
    }

    function applyNow(): void {
        const val = (RuntimeState.gameMode ? gameModeOpacity : normalOpacity).toFixed(2);
        applyProc.command = ["hyprctl", "eval", `hl.window_rule({ match = { fullscreen = false }, opacity = "${val} override" })`];
        applyProc.running = true;
    }

    FileView {
        id: configFile
        path: root.configPath
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (typeof data.normal === "number")
                    root.normalOpacity = root.clampOpacity(data.normal);
                if (typeof data.gameMode === "number")
                    root.gameModeOpacity = root.clampOpacity(data.gameMode);
                root.apply();
            } catch (e) {
            }
        }
    }

    Timer {
        id: applyTimer
        interval: 30
        repeat: false
        onTriggered: root.applyNow()
    }

    Process {
        id: applyProc
    }

    Process {
        id: saveProc
    }
}
