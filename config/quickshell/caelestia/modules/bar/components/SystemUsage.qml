pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Services
import qs.components

StyledRect {
    id: root

    required property ScreenState screenState

    readonly property int cpuPct: Math.round((Cpu.percentage ?? 0) * 100)
    readonly property int memPct: Math.round((Memory.percentage ?? 0) * 100)

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    color: Colours.tPalette.surfaceContainer
    radius: Tokens.rounding.full

    ServiceRef {
        service: Cpu
    }

    ServiceRef {
        service: Memory
    }

    StateLayer {
        radius: root.radius
        onClicked: {
            const perfIdx = (Config.dashboard.showDashboard ? 1 : 0) + (Config.dashboard.showMedia ? 1 : 0);
            if (root.screenState.dashboard && root.screenState.dashboardTab === perfIdx) {
                root.screenState.dashboard = false;
            } else {
                root.screenState.dashboardTab = perfIdx;
                root.screenState.dashboard = true;
            }
        }
    }

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Tokens.spacing.small

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 0

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "memory"
                color: root.cpuPct >= 85 ? Colours.palette.error : Colours.palette.secondary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: `${root.cpuPct}%`
                font: Tokens.font.mono.builders.small.scale(0.95).build()
                color: root.cpuPct >= 85 ? Colours.palette.error : Colours.palette.secondary
            }
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 0

            MaterialIcon {
                Layout.alignment: Qt.AlignHCenter
                text: "memory_alt"
                color: root.memPct >= 85 ? Colours.palette.error : Colours.palette.secondary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: `${root.memPct}%`
                font: Tokens.font.mono.builders.small.scale(0.95).build()
                color: root.memPct >= 85 ? Colours.palette.error : Colours.palette.secondary
            }
        }
    }
}
