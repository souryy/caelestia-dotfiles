pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import Caelestia.Services
import qs.components
import qs.services

StyledRect {
    id: root

    required property ScreenState screenState

    readonly property int cpuPct: Math.round((Cpu.percentage ?? 0) * 100)
    readonly property int cpuTemp: Math.round(Cpu.temperature ?? 0)
    readonly property int memPct: Math.round((Memory.percentage ?? 0) * 100)
    readonly property int gpuPct: Math.round(Gpu.percentage * 100)
    readonly property int gpuTemp: Math.round(Gpu.temperature)
    readonly property int storagePct: Math.round((Storage.percentage ?? 0) * 100)
    readonly property real netTotal: (NetworkUsage.downloadSpeed ?? 0) + (NetworkUsage.uploadSpeed ?? 0)

    function formatCompactSpeed(bps: real): string {
        if (bps >= 1024 * 1024 * 1024)
            return `${(bps / (1024 * 1024 * 1024)).toFixed(1)}G`;
        if (bps >= 1024 * 1024)
            return `${(bps / (1024 * 1024)).toFixed(1)}M`;
        if (bps >= 1024)
            return `${Math.round(bps / 1024)}K`;
        return `${Math.round(bps)}B`;
    }

    readonly property int vPad: SystemUsageConfig.background ? Tokens.padding.medium : Tokens.padding.extraSmall

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: layout.implicitHeight + vPad * 2

    color: SystemUsageConfig.background ? Colours.tPalette.surfaceContainer : Qt.alpha(Colours.tPalette.surfaceContainer, 0)
    radius: Tokens.rounding.full

    Loader {
        active: SystemUsageConfig.enabled && (SystemUsageConfig.showGpu || SystemUsageConfig.showGpuTemp)
        sourceComponent: ServiceRef {
            service: Gpu
        }
    }

    Loader {
        active: SystemUsageConfig.enabled && (SystemUsageConfig.showCpu || SystemUsageConfig.showCpuTemp)
        sourceComponent: ServiceRef {
            service: Cpu
        }
    }

    Loader {
        active: SystemUsageConfig.enabled && SystemUsageConfig.showRam
        sourceComponent: ServiceRef {
            service: Memory
        }
    }

    Loader {
        active: SystemUsageConfig.enabled && SystemUsageConfig.showStorage
        sourceComponent: ServiceRef {
            service: Storage
        }
    }

    Loader {
        active: SystemUsageConfig.enabled && SystemUsageConfig.showNetwork
        sourceComponent: ServiceRef {
            service: NetworkUsage
        }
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

        MetricItem {
            visible: SystemUsageConfig.showCpu
            icon: "memory"
            label: `${root.cpuPct}%`
            alert: root.cpuPct >= 85
        }

        MetricItem {
            visible: SystemUsageConfig.showCpuTemp
            icon: "thermostat"
            label: `${root.cpuTemp}°`
            alert: root.cpuTemp >= 85
        }

        MetricItem {
            visible: SystemUsageConfig.showGpu
            icon: "desktop_windows"
            label: `${root.gpuPct}%`
            alert: root.gpuPct >= 85
        }

        MetricItem {
            visible: SystemUsageConfig.showGpuTemp
            icon: "device_thermostat"
            label: `${root.gpuTemp}°`
            alert: root.gpuTemp >= 85
        }

        MetricItem {
            visible: SystemUsageConfig.showRam
            icon: "memory_alt"
            label: `${root.memPct}%`
            alert: root.memPct >= 85
        }

        MetricItem {
            visible: SystemUsageConfig.showStorage
            icon: "hard_disk"
            label: `${root.storagePct}%`
            alert: root.storagePct >= 90
        }

        MetricItem {
            visible: SystemUsageConfig.showNetwork
            icon: "swap_vert"
            label: root.formatCompactSpeed(root.netTotal)
            alert: false
        }
    }

    component MetricItem: ColumnLayout {
        required property string icon
        required property string label
        property bool alert: false

        Layout.alignment: Qt.AlignHCenter
        spacing: 0

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            text: parent.icon
            color: parent.alert ? Colours.palette.error : Colours.palette.secondary
            fontStyle: Tokens.font.icon.medium
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: parent.label
            font: Tokens.font.mono.builders.small.scale(0.95).build()
            color: parent.alert ? Colours.palette.error : Colours.palette.secondary
        }
    }
}
