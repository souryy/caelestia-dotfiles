pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.State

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

    property int scaledGpuPct: 0
    property int gpuTempC: 0

    readonly property bool anyVisible: enabled && (showCpu || showCpuTemp || showRam || showGpu || showGpuTemp || showStorage || showNetwork)
    readonly property bool needNvidiaPoll: enabled && !RuntimeState.gameMode && (showGpu || showGpuTemp)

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
        id: nvProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,clocks.current.graphics,clocks.max.graphics,temperature.gpu", "--format=csv,noheader,nounits"]
        running: root.needNvidiaPoll
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",").map(s => Number(s.trim()));
                if (parts.length === 4 && parts[2] > 0 && !Number.isNaN(parts[0]) && !Number.isNaN(parts[1])) {
                    const scaled = Math.min(100, Math.max(0, Math.round(parts[0] * (parts[1] / parts[2]))));
                    root.scaledGpuPct = scaled;
                    if (!Number.isNaN(parts[3]))
                        root.gpuTempC = Math.round(parts[3]);
                }
            }
        }
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.needNvidiaPoll
        onTriggered: {
            if (!nvProc.running)
                nvProc.running = true;
        }
    }

    Process {
        id: saveProc
    }
}
