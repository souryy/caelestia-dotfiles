pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import M3Shapes
import Caelestia.Components
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property var modelData
    required property int index
    required property string activeWsAddress
    required property string ws
    required property HyprlandMonitor monitor

    required property int displayType
    required property bool showWindows
    required property var iconRules
    property string activeLabel
    property string occupiedLabel
    property string label

    readonly property list<HyprlandToplevel> toplevels: Hypr.toplevelsForWs(ws, GlobalConfig.bar.workspaces.ignoredTags)
    readonly property bool isOccupied: toplevels.length > 0
    readonly property bool hasWindows: isOccupied && showWindows && Config.bar.workspaces.maxWindowIcons > 0
    readonly property bool focused: !!ws && activeWsAddress === ws
    readonly property list<int> focusedShapeList: [MaterialShape.Slanted, MaterialShape.Oval, MaterialShape.Pill, MaterialShape.Triangle, MaterialShape.Arrow, MaterialShape.Diamond, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.VerySunny, MaterialShape.Sunny, MaterialShape.Cookie4Sided, MaterialShape.Cookie6Sided, MaterialShape.Cookie7Sided, MaterialShape.Cookie9Sided, MaterialShape.Cookie12Sided, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Ghostish]

    property color offMonitorColour: Colours.palette.outlineVariant
    readonly property bool onOtherMonitor: {
        if (Config.bar.workspaces.perMonitor)
            return false;
        const mon = Hypr.workspaceByAddress(ws)?.monitor;
        return !!(mon && mon !== monitor);
    }
    readonly property color fgColour: {
        if (onOtherMonitor)
            return offMonitorColour;
        if (focused)
            return Colours.palette.onPrimary;
        if (isOccupied || Config.bar.workspaces.occupiedBg)
            return Colours.palette.onSurface;
        return Colours.layer(Colours.palette.outlineVariant, 2);
    }

    function resolveAppIconPath(winClass: string): string {
        if (!winClass)
            return "";
        const lower = winClass.toLowerCase();
        if (lower === "helium" || lower === "helium-browser")
            return Quickshell.iconPath("helium-browser", true) || "";
        if (lower === "antigravity-app")
            return Quickshell.iconPath("antigravity", true) || "";
        const entry = DesktopEntries.heuristicLookup(winClass);
        if (entry?.icon) {
            const p = Quickshell.iconPath(entry.icon, true);
            if (p)
                return p;
        }
        const direct = Quickshell.iconPath(lower, true);
        if (direct)
            return direct;
        return "";
    }

    function updateShape(): void {
        const shape = indicator.item as MaterialShape;
        if (!shape)
            return;

        if (focused)
            shape.shape = focusedShapeList[Math.floor(Math.random() * focusedShapeList.length)];
        else
            shape.shape = Qt.binding(() => isOccupied ? MaterialShape.Square : MaterialShape.Circle);
    }

    anchors.horizontalCenter: parent?.horizontalCenter
    LazyListView.preferredHeight: LazyListView.removing ? 0 : layout.implicitHeight + (hasWindows ? Tokens.padding.extraSmall : 0)
    LazyListView.visibleHeight: LazyListView.preferredHeight

    opacity: LazyListView.removing || LazyListView.adding ? 0 : 1

    onFocusedChanged: updateShape()
    Component.onCompleted: updateShape()

    Behavior on LazyListView.visibleHeight {
        Anim {}
    }

    Behavior on y {
        enabled: root.LazyListView.ready

        Anim {}
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    Component {
        id: shapeComponent

        MaterialShape {
            implicitSize: Tokens.sizes.bar.innerWidth - Tokens.padding.small

            color: root.fgColour
            scale: root.focused ? 2 / 3 : root.isOccupied ? 1 / 3 : 1 / 4

            animationEasing: Tokens.anim.expressiveDefaultSpatial
            animationDuration: Tokens.anim.durations.expressiveDefaultSpatial * Tokens.anim.durations.scale

            Behavior on color {
                CAnim {}
            }

            Behavior on scale {
                Anim {}
            }
        }
    }

    Component {
        id: textComponent

        StyledText {
            animate: true
            text: {
                if (root.focused) {
                    const label = root.activeLabel;
                    if (label)
                        return label;
                }

                if (root.focused || root.isOccupied) {
                    const label = root.occupiedLabel;
                    if (label)
                        return label;
                }

                const label = root.label;
                if (label)
                    return label;

                const ws = Hypr.workspaceByAddress(root.ws);
                const wsName = !ws || Number.isInteger(Number(root.ws)) ? root.ws : Hypr.trimWsName(ws.name)[0];

                const capitalisation = Config.bar.workspaces.capitalisation;
                if (capitalisation === BarWorkspaceCapitalisation.Upper)
                    return String(wsName).toUpperCase();
                else if (capitalisation === BarWorkspaceCapitalisation.Lower)
                    return String(wsName).toLowerCase();
                return wsName;
            }
            color: root.fgColour
            verticalAlignment: Qt.AlignVCenter
            font.family: Tokens.font.workspaces
        }
    }

    Component {
        id: iconComponent

        MaterialIcon {
            fill: 1
            grade: 25
            text: iconCacher.icon
            color: root.fgColour
            verticalAlignment: Qt.AlignVCenter

            WsIconCacher {
                id: iconCacher
            }
        }
    }

    Component {
        id: iconLoaderComponent

        Loader {
            sourceComponent: loaderIconCacher.icon ? iconComponent : textComponent

            WsIconCacher {
                id: loaderIconCacher
            }
        }
    }

    ColumnLayout {
        id: layout

        anchors.fill: parent
        spacing: 0

        Loader {
            id: indicator

            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            Layout.preferredHeight: Tokens.sizes.bar.innerWidth - Tokens.padding.small
            sourceComponent: {
                if (root.displayType === BarWorkspaceDisplay.Icons)
                    return iconLoaderComponent;
                if (root.displayType === BarWorkspaceDisplay.Text)
                    return textComponent;
                return shapeComponent;
            }

            onItemChanged: root.updateShape()
        }

        Loader {
            id: windows

            asynchronous: true

            Layout.fillWidth: true
            Layout.topMargin: 0
            Layout.bottomMargin: 2
            Layout.preferredHeight: root.hasWindows && item ? (item as LazyListView).layoutHeight : 0

            visible: active
            active: root.showWindows && Config.bar.workspaces.maxWindowIcons > 0

            sourceComponent: LazyListView {
                spacing: WorkspaceIconsConfig.showAppIcons ? 3 : 0
                implicitHeight: contentHeight
                cullDelegates: false
                removeDuration: Tokens.anim.durations.expressiveDefaultEffects

                model: ScriptModel {
                    values: {
                        const windows = root.toplevels;
                        const maxIcons = root.Config.bar.workspaces.maxWindowIcons;
                        // Deduplicate identical app classes per workspace to keep the bar clean and compact
                        const seen = {};
                        const unique = [];
                        for (let i = 0; i < windows.length; i++) {
                            const w = windows[i];
                            const cls = (w?.lastIpcObject?.class ?? "").toLowerCase();
                            const key = cls || `win_${i}`;
                            if (!seen[key]) {
                                seen[key] = true;
                                unique.push(w);
                            }
                        }
                        return maxIcons > 0 ? unique.slice(0, maxIcons) : unique;
                    }
                }

                delegate: Item {
                    id: win

                    required property var modelData
                    required property int index

                    readonly property string winClass: modelData?.lastIpcObject?.class ?? ""
                    readonly property string appIconPath: WorkspaceIconsConfig.showAppIcons ? root.resolveAppIconPath(winClass) : ""
                    readonly property real iconSize: 16

                    anchors.horizontalCenter: parent?.horizontalCenter
                    implicitWidth: iconSize + 2
                    implicitHeight: appIconPath ? (iconSize + 2) : fallbackIcon.implicitHeight

                    opacity: LazyListView.adding || LazyListView.removing ? 0 : 1

                    Loader {
                        anchors.centerIn: parent
                        active: win.appIconPath !== ""
                        width: win.iconSize
                        height: win.iconSize

                        sourceComponent: IconImage {
                            anchors.fill: parent
                            asynchronous: true
                            mipmap: true
                            source: win.appIconPath

                            layer.enabled: WorkspaceIconsConfig.recolourAppIcons
                            layer.effect: MultiEffect {
                                // Scheme-tinted grayscale that preserves sharp internal contrast & shapes
                                saturation: -0.9
                                colorization: 0.78
                                contrast: 0.14
                                brightness: root.focused ? -0.1 : 0.08
                                colorizationColor: root.onOtherMonitor ? root.offMonitorColour : (root.focused ? Colours.palette.onPrimary : Colours.palette.secondary)
                            }
                        }
                    }

                    MaterialIcon {
                        id: fallbackIcon

                        anchors.centerIn: parent
                        visible: win.appIconPath === ""
                        grade: 0
                        horizontalAlignment: Text.AlignHCenter
                        text: Icons.getAppCategoryIcon(win.winClass, "terminal")
                        color: root.onOtherMonitor ? root.offMonitorColour : (root.focused ? Colours.palette.onPrimary : Colours.palette.onSurfaceVariant)
                    }

                    Behavior on opacity {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }

                    Behavior on y {
                        Anim {}
                    }
                }
            }
        }
    }

    component WsIconCacher: QtObject {
        id: cacher

        property string name
        readonly property string icon: Icons.matchIconRuleList(Hypr.trimWsName(name), root.iconRules)
        readonly property HyprlandWorkspace wsObj: Hypr.workspaceByAddress(root.ws) ?? null

        readonly property Connections conn: Connections {
            function onNameChanged(): void {
                cacher.updateName();
            }

            target: cacher.wsObj
        }

        function updateName(): void {
            if (wsObj)
                name = wsObj.name;
        }

        onWsObjChanged: updateName()
        Component.onCompleted: updateName()
    }
}
