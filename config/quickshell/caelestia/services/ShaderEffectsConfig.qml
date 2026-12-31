pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Scheme
import Caelestia.State

Singleton {
    id: root

    readonly property string configPath: "/home/soury/.config/caelestia/shader-effects.json"
    readonly property string shadersDir: "/home/soury/.config/caelestia/shaders"

    property bool hyprglassEnabled: true
    property string panelShader: "bevel.frag.qsb"
    property real panelIntensity: 0.8
    property real panelEdgeWidth: 3.0
    property string backgroundShader: ""
    property list<real> backgroundParameters: []

    readonly property url panelShaderUrl: resolveShaderUrl(panelShader)
    readonly property url backgroundShaderUrl: resolveShaderUrl(backgroundShader)
    readonly property list<real> panelParameters: [panelIntensity, panelEdgeWidth, 0, 0]

    function resolveShaderUrl(name: string): url {
        const s = (name ?? "").trim();
        if (!s || !s.endsWith(".qsb"))
            return "";
        if (s.startsWith("file:///"))
            return s;
        if (s.startsWith("/"))
            return `file://${s}`;
        if (s.includes("/") || s.includes(":"))
            return "";
        return `file://${shadersDir}/${s}`;
    }

    function setPanelShader(name: string): void {
        if (panelShader === name)
            return;
        panelShader = name;
        save();
    }

    function setPanelIntensity(v: real): void {
        const next = Math.round(Math.min(1.5, Math.max(0.1, v)) * 100) / 100;
        if (Math.abs(next - panelIntensity) < 0.005)
            return;
        panelIntensity = next;
        save();
    }

    function setPanelEdgeWidth(v: real): void {
        const next = Math.round(Math.min(8.0, Math.max(1.0, v)) * 10) / 10;
        if (Math.abs(next - panelEdgeWidth) < 0.05)
            return;
        panelEdgeWidth = next;
        save();
    }

    function setHyprglassEnabled(v: bool): void {
        if (hyprglassEnabled === v)
            return;
        hyprglassEnabled = v;
        save();
        applyHyprglass();
    }

    function applyHyprglass(): void {
        const active = hyprglassEnabled && !RuntimeState.gameMode;
        const theme = Colours.mode === ColoursImpl.Light ? "light" : "dark";
        const lua = `if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = ${active ? "true" : "false"}, default_theme = "${theme}" }) end`;
        hgProc.command = ["hyprctl", "eval", lua];
        hgProc.running = true;
    }

    function resetDefaults(): void {
        hyprglassEnabled = true;
        panelShader = "";
        panelIntensity = 0.8;
        panelEdgeWidth = 3.0;
        backgroundShader = "";
        backgroundParameters = [];
        save();
        applyHyprglass();
    }

    function save(): void {
        const payload = JSON.stringify({
            hyprglass: {
                enabled: hyprglassEnabled
            },
            panels: {
                shader: panelShader,
                intensity: panelIntensity,
                edgeWidth: panelEdgeWidth
            },
            background: {
                shader: backgroundShader,
                parameters: backgroundParameters
            }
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
                if (data.hyprglass && typeof data.hyprglass.enabled === "boolean")
                    root.hyprglassEnabled = data.hyprglass.enabled;
                if (data.panels) {
                    if (typeof data.panels.shader === "string")
                        root.panelShader = data.panels.shader;
                    if (typeof data.panels.intensity === "number")
                        root.panelIntensity = Math.min(1.5, Math.max(0.1, data.panels.intensity));
                    if (typeof data.panels.edgeWidth === "number")
                        root.panelEdgeWidth = Math.min(8.0, Math.max(1.0, data.panels.edgeWidth));
                }
                if (data.background) {
                    if (typeof data.background.shader === "string")
                        root.backgroundShader = data.background.shader;
                    if (Array.isArray(data.background.parameters))
                        root.backgroundParameters = data.background.parameters;
                }
                root.applyHyprglass();
            } catch (e) {
            }
        }
    }

    Connections {
        function onModeChanged(): void {
            root.applyHyprglass();
        }

        target: Colours
    }

    Connections {
        function onGameModeChanged(): void {
            root.applyHyprglass();
        }

        target: RuntimeState
    }

    Process {
        id: hgProc
    }

    Process {
        id: saveProc
    }
}
