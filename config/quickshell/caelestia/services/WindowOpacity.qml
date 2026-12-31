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
    property bool blurEnabled: true
    property int blurSize: 8
    property int blurPasses: 2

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

    function setBlurEnabled(v: bool): void {
        if (blurEnabled === v)
            return;
        blurEnabled = v;
        save();
        if (!RuntimeState.gameMode)
            apply();
    }

    function setBlurSize(v: int): void {
        const next = Math.min(20, Math.max(1, Math.round(v)));
        if (blurSize === next)
            return;
        blurSize = next;
        save();
        if (!RuntimeState.gameMode)
            apply();
    }

    function setBlurPasses(v: int): void {
        const next = Math.min(5, Math.max(1, Math.round(v)));
        if (blurPasses === next)
            return;
        blurPasses = next;
        save();
        if (!RuntimeState.gameMode)
            apply();
    }

    function resetDefaults(): void {
        normalOpacity = 0.95;
        gameModeOpacity = 1.0;
        blurEnabled = true;
        blurSize = 8;
        blurPasses = 2;
        save();
        apply();
    }

    function save(): void {
        const payload = JSON.stringify({
            normal: normalOpacity,
            gameMode: gameModeOpacity,
            blurEnabled: blurEnabled,
            blurSize: blurSize,
            blurPasses: blurPasses
        }, null, 2) + "\n";
        saveProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "--", payload, configPath];
        saveProc.running = true;
    }

    function apply(): void {
        applyTimer.restart();
    }

    function applyNow(): void {
        const val = (RuntimeState.gameMode ? gameModeOpacity : normalOpacity).toFixed(2);
        let lua = `hl.window_rule({ match = { fullscreen = false }, opacity = "${val} override" })`;
        lua += `; hl.window_rule({ match = { class = "(?i)(helium|firefox|brave-browser|chromium|google-chrome|zen|microsoft-edge|vivaldi).*", title = ".*(YouTube|Picture(-| )in(-| )[Pp]icture).*" }, opaque = true, opacity = "1.0 override" })`;
        if (!RuntimeState.gameMode) {
            const bEn = blurEnabled ? "true" : "false";
            lua += `; hl.config({ decoration = { blur = { enabled = ${bEn}, size = ${blurSize}, passes = ${blurPasses} } } })`;
        }
        applyProc.command = ["hyprctl", "eval", lua];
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
                if (typeof data.blurEnabled === "boolean")
                    root.blurEnabled = data.blurEnabled;
                if (typeof data.blurSize === "number")
                    root.blurSize = Math.min(20, Math.max(1, Math.round(data.blurSize)));
                if (typeof data.blurPasses === "number")
                    root.blurPasses = Math.min(5, Math.max(1, Math.round(data.blurPasses)));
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
