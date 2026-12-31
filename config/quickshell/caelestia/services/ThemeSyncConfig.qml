pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Scheme

Singleton {
    id: root

    readonly property string configPath: "/home/soury/.config/caelestia/theme-sync.json"
    property bool telegram: true
    property bool antigravity: true
    property bool chromium: true
    property bool pendingSync: false

    function setOpt(key: string, val: bool): void {
        if (root[key] === val)
            return;
        root[key] = val;
        save();
        if (val)
            syncNow();
    }

    function save(): void {
        const payload = JSON.stringify({
            telegram: telegram,
            antigravity: antigravity,
            chromium: chromium
        }, null, 2) + "\n";
        saveProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "--", payload, configPath];
        saveProc.running = true;
    }

    function buildColorPayload(): string {
        const p = Colours.palette;
        return JSON.stringify({
            _mode: Colours.mode === ColoursImpl.Light ? "light" : "dark",
            background: p.surface.toString(),
            onBackground: p.onSurface.toString(),
            surface: p.surface.toString(),
            surfaceDim: p.surfaceDim.toString(),
            surfaceBright: p.surfaceBright.toString(),
            surfaceContainer: p.surfaceContainer.toString(),
            surfaceContainerHigh: p.surfaceContainerHigh.toString(),
            surfaceContainerHighest: p.surfaceContainerHighest.toString(),
            surfaceContainerLow: p.surfaceContainerLow.toString(),
            surfaceContainerLowest: p.surfaceContainerLowest.toString(),
            onSurface: p.onSurface.toString(),
            onSurfaceVariant: p.onSurfaceVariant.toString(),
            primary: p.primary.toString(),
            onPrimary: p.onPrimary.toString(),
            primaryContainer: p.primaryContainer.toString(),
            secondary: p.secondary.toString(),
            tertiary: p.tertiary.toString(),
            outline: p.outline.toString(),
            outlineVariant: p.outlineVariant.toString(),
            error: p.error.toString(),
            success: p.success.toString()
        });
    }

    function sync(): void {
        if (!telegram && !antigravity && !chromium)
            return;
        syncTimer.restart();
    }

    function syncNow(): void {
        if (!telegram && !antigravity && !chromium)
            return;
        if (syncProc.running) {
            pendingSync = true;
            return;
        }
        pendingSync = false;
        const args = ["/home/soury/.local/bin/caelestia-theme-sync", "--colors-json", buildColorPayload()];
        if (telegram)
            args.push("--telegram");
        if (antigravity)
            args.push("--antigravity");
        if (chromium)
            args.push("--chromium");
        syncProc.command = args;
        syncProc.running = true;
    }

    FileView {
        id: configFile
        path: root.configPath
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (typeof data.telegram === "boolean")
                    root.telegram = data.telegram;
                if (typeof data.antigravity === "boolean")
                    root.antigravity = data.antigravity;
                if (typeof data.chromium === "boolean")
                    root.chromium = data.chromium;
            } catch (e) {
            }
        }
    }

    Timer {
        id: syncTimer
        interval: 16
        repeat: false
        onTriggered: root.syncNow()
    }

    Process {
        id: syncProc
        onExited: {
            if (root.pendingSync) {
                root.pendingSync = false;
                root.syncNow();
            }
        }
    }

    Process {
        id: saveProc
    }
}
