pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: "/home/soury/.config/caelestia/workspace-icons.json"
    property bool showAppIcons: true
    property bool recolourAppIcons: true

    function setShowAppIcons(v: bool): void {
        if (showAppIcons === v)
            return;
        showAppIcons = v;
        save();
    }

    function setRecolourAppIcons(v: bool): void {
        if (recolourAppIcons === v)
            return;
        recolourAppIcons = v;
        save();
    }

    function save(): void {
        const payload = JSON.stringify({
            showAppIcons: showAppIcons,
            recolourAppIcons: recolourAppIcons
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
                if (typeof data.showAppIcons === "boolean")
                    root.showAppIcons = data.showAppIcons;
                if (typeof data.recolourAppIcons === "boolean")
                    root.recolourAppIcons = data.recolourAppIcons;
            } catch (e) {
            }
        }
    }

    Process {
        id: saveProc
    }
}
