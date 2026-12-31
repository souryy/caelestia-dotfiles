pragma ComponentBehavior: Bound

import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("System usage")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // General
        SectionHeader {
            first: true
            text: Tr.tr("General")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Enabled")
            subtext: Tr.tr("Show the system usage widget in the taskbar")
            checked: SystemUsageConfig.enabled
            onToggled: SystemUsageConfig.setOpt("enabled", checked)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Background")
            subtext: Tr.tr("Draw a pill background behind the indicators")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.background
            onToggled: SystemUsageConfig.setOpt("background", checked)
        }

        // Metrics
        SectionHeader {
            text: Tr.tr("Metrics")
        }

        ToggleRow {
            first: true
            text: Tr.tr("CPU usage")
            subtext: Tr.tr("Show processor utilization percentage")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showCpu
            onToggled: SystemUsageConfig.setOpt("showCpu", checked)
        }

        ToggleRow {
            text: Tr.tr("CPU temperature")
            subtext: Tr.tr("Show processor temperature in °C")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showCpuTemp
            onToggled: SystemUsageConfig.setOpt("showCpuTemp", checked)
        }

        ToggleRow {
            text: Tr.tr("GPU usage")
            subtext: Tr.tr("Show clock-normalized NVIDIA GPU percentage")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showGpu
            onToggled: SystemUsageConfig.setOpt("showGpu", checked)
        }

        ToggleRow {
            text: Tr.tr("GPU temperature")
            subtext: Tr.tr("Show GPU temperature in °C")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showGpuTemp
            onToggled: SystemUsageConfig.setOpt("showGpuTemp", checked)
        }

        ToggleRow {
            text: Tr.tr("RAM usage")
            subtext: Tr.tr("Show memory utilization percentage")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showRam
            onToggled: SystemUsageConfig.setOpt("showRam", checked)
        }

        ToggleRow {
            text: Tr.tr("Storage usage")
            subtext: Tr.tr("Show disk utilization percentage")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showStorage
            onToggled: SystemUsageConfig.setOpt("showStorage", checked)
        }

        ToggleRow {
            last: true
            text: Tr.tr("Network speed")
            subtext: Tr.tr("Show combined network throughput")
            disabled: !SystemUsageConfig.enabled
            checked: SystemUsageConfig.showNetwork
            onToggled: SystemUsageConfig.setOpt("showNetwork", checked)
        }
    }
}
