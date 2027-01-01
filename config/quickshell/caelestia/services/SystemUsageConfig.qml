pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: "/home/soury/.config/caelestia/system-usage.json"

    property bool enabled: true
    property bool background: true
    property bool showCpu: true
    property bool showCpuTemp: false
    property bool showRam: true
    property bool showGpu: true
    property bool showGpuTemp: false
    property bool showStorage: false
    property bool showNetwork: false

    readonly property bool anyVisible: enabled && (showCpu || showCpuTemp || showRam || showGpu || showGpuTemp || showStorage || showNetwork)

    function setOpt(key: string, val: bool): void {
        if (root[key] === val)
            return;
        root[key] = val;
        save();
    }

    function save(): void {
        const payload = JSON.stringify({
            enabled: enabled,
            background: background,
            showCpu: showCpu,
            showCpuTemp: showCpuTemp,
            showRam: showRam,
            showGpu: showGpu,
            showGpuTemp: showGpuTemp,
            showStorage: showStorage,
            showNetwork: showNetwork
        }, null, 2) + "\n";
        saveProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "--", payload, configPath];
        saveProc.running = true;
    }

    FileView {
        id: configFile
        path: root.configPath
        onLoaded: {
            try {
                const data = JSON.parse(text());
                const keys = ["enabled", "background", "showCpu", "showCpuTemp", "showRam", "showGpu", "showGpuTemp", "showStorage", "showNetwork"];
                for (const k of keys) {
                    if (typeof data[k] === "boolean")
                        root[k] = data[k];
                }
            } catch (e) {
            }
        }
    }

    Process {
        id: saveProc
    }
}
