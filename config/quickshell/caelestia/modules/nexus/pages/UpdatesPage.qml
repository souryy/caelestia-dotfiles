pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    // "system" (pacman official repos) or "aur" (yay AUR packages)
    property string activeSource: "system"

    readonly property string query: searchField.text.trim().toLowerCase()
    readonly property var sourceList: activeSource === "aur" ? SystemUpdates.aurUpdates : SystemUpdates.repoUpdates
    readonly property var filteredList: filterUpdates(sourceList, query)
    readonly property var filteredApps: filteredList.filter(item => !!item.isApp)
    readonly property var filteredSystem: filteredList.filter(item => !item.isApp)

    function filterUpdates(list: var, q: string): var {
        if (!q)
            return list;
        return list.filter(item => {
            const nameMatch = (item.name ?? "").toLowerCase().includes(q);
            const appMatch = (item.appName ?? "").toLowerCase().includes(q);
            const descMatch = (item.description ?? "").toLowerCase().includes(q);
            return nameMatch || appMatch || descMatch;
        });
    }

    readonly property bool updatesDisabled: SystemUpdates.updating || SystemUpdates.checking || SystemUpdates.isStale

    function formattedLastChecked(): string {
        if (SystemUpdates.lastCheckedMs <= 0 || !SystemUpdates.lastChecked)
            return Tr.tr("Not checked yet");
        const fmt = Units.twelveHourClock ? "h:mm AP" : "HH:mm";
        const mins = Math.max(0, Math.floor((SystemUpdates.nowMs - SystemUpdates.lastCheckedMs) / 60000));
        const base = Tr.tr("Last checked: %1").arg(Tr.formatDateTime(SystemUpdates.lastChecked, fmt));
        if (SystemUpdates.isStale)
            return `${base} (${mins}m ago · rescan required)`;
        return mins > 0 ? `${base} (${mins}m ago)` : `${base} (just now)`;
    }

    title: Tr.tr("Updates")
    Component.onCompleted: {
        SystemUpdates.nowMs = Date.now();
        if (SystemUpdates.cacheLoaded && SystemUpdates.lastCheckedMs <= 0)
            SystemUpdates.check(true);
    }

    readonly property Connections _cacheConn: Connections {
        function onCacheLoadedChanged(): void {
            if (SystemUpdates.cacheLoaded && SystemUpdates.lastCheckedMs <= 0)
                SystemUpdates.check(true);
        }

        target: SystemUpdates
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Play Store style summary card
        ConnectedRect {
            Layout.fillWidth: true
            first: true
            last: true
            implicitHeight: summaryLayout.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: summaryLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.medium

                    MaterialIcon {
                        text: SystemUpdates.checking ? "sync" : SystemUpdates.totalCount > 0 ? "system_update_alt" : "check_circle"
                        color: SystemUpdates.totalCount > 0 ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                        fontStyle: Tokens.font.icon.large
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall / 2

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                if (SystemUpdates.checking)
                                    return Tr.tr("Checking for updates…");
                                if (SystemUpdates.totalCount === 0)
                                    return Tr.tr("System is up to date");
                                return Tr.tr("%1 updates available").arg(SystemUpdates.totalCount);
                            }
                            font: Tokens.font.title.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: {
                                const dl = SystemUpdates.formatSize(SystemUpdates.totalRepoDownloadBytes);
                                const counts = Tr.tr("%1 System (pacman) · %2 AUR (yay)").arg(SystemUpdates.repoUpdates.length).arg(SystemUpdates.aurUpdates.length);
                                return dl ? `${counts} · ${dl} download` : counts;
                            }
                            color: Colours.palette.onSurfaceVariant
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.formattedLastChecked()
                            color: Colours.palette.outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: SystemUpdates.isStale && SystemUpdates.lastCheckedMs > 0 && !SystemUpdates.checking
                    text: Tr.tr("Scan is older than 10 minutes. Click Check now to refresh before updating.")
                    color: Colours.palette.tertiary
                    font: Tokens.font.body.small
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: SystemUpdates.error.length > 0
                    text: SystemUpdates.error
                    color: Colours.palette.error
                    font: Tokens.font.body.small
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconTextButton {
                        icon: "refresh"
                        text: SystemUpdates.checking ? Tr.tr("Checking…") : Tr.tr("Check now")
                        type: SystemUpdates.isStale ? TextButton.Filled : TextButton.Tonal
                        disabled: SystemUpdates.checking || SystemUpdates.updating
                        onClicked: SystemUpdates.check(true)
                    }

                    IconTextButton {
                        icon: "system_update_alt"
                        text: SystemUpdates.updating && SystemUpdates.updatingTarget === "__all__" ? Tr.tr("Updating…") : Tr.tr("Update all")
                        type: SystemUpdates.isStale ? TextButton.Tonal : TextButton.Filled
                        disabled: root.updatesDisabled || SystemUpdates.totalCount === 0
                        onClicked: SystemUpdates.updateAll()
                    }
                }
            }
        }

        // Source filter tabs: System (pacman) vs AUR (yay)
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.large
            spacing: Tokens.spacing.small

            IconTextButton {
                Layout.fillWidth: true
                icon: "inventory_2"
                text: {
                    const dl = SystemUpdates.formatSize(SystemUpdates.totalRepoDownloadBytes);
                    const base = Tr.tr("System (%1)").arg(SystemUpdates.repoUpdates.length);
                    return dl ? `${base} · ${dl}` : base;
                }
                type: root.activeSource === "system" ? TextButton.Filled : TextButton.Tonal
                onClicked: root.activeSource = "system"
            }

            IconTextButton {
                Layout.fillWidth: true
                icon: "build"
                text: Tr.tr("AUR (%1)").arg(SystemUpdates.aurUpdates.length)
                type: root.activeSource === "aur" ? TextButton.Filled : TextButton.Tonal
                onClicked: root.activeSource = "aur"
            }
        }

        // Tab toolbar: Search + Update all in active source
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            spacing: Tokens.spacing.small
            visible: root.sourceList.length > 0

            StyledTextField {
                id: searchField

                Layout.fillWidth: true
                placeholderText: root.activeSource === "aur" ? Tr.tr("Filter AUR packages...") : Tr.tr("Filter System packages...")
                leadingIcon: "search"
            }

            TextButton {
                text: {
                    if (root.activeSource === "aur")
                        return SystemUpdates.updating && SystemUpdates.updatingTarget === "__aur__" ? Tr.tr("Updating…") : Tr.tr("Update all AUR");
                    return SystemUpdates.updating && SystemUpdates.updatingTarget === "__repo__" ? Tr.tr("Updating…") : Tr.tr("Update all System");
                }
                type: TextButton.Tonal
                disabled: root.updatesDisabled || root.sourceList.length === 0
                onClicked: {
                    if (root.activeSource === "aur")
                        SystemUpdates.updateAllAur();
                    else
                        SystemUpdates.updateAllRepo();
                }
            }
        }

        // Empty state for selected tab
        ConnectedRect {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            first: true
            last: true
            visible: !SystemUpdates.checking && root.sourceList.length === 0
            implicitHeight: emptyCol.implicitHeight + Tokens.padding.extraLarge * 2

            ColumnLayout {
                id: emptyCol

                anchors.centerIn: parent
                spacing: Tokens.spacing.small

                MaterialIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "check_circle"
                    color: Colours.palette.primary
                    fontStyle: Tokens.font.icon.large
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.activeSource === "aur" ? Tr.tr("All AUR packages are up to date") : Tr.tr("All System packages are up to date")
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.body.medium
                }
            }
        }

        // Subsection 1: Applications (GUI apps with .desktop files & real app icons)
        SectionHeader {
            visible: root.filteredApps.length > 0
            text: Tr.tr("Applications (%1)").arg(root.filteredApps.length)
        }

        Repeater {
            model: root.filteredApps

            delegate: PackageUpdateRow {
                required property int index
                required property var modelData

                pkg: modelData
                first: index === 0
                last: index === root.filteredApps.length - 1
            }
        }

        // Subsection 2: Drivers, Libraries & Services (non-GUI packages)
        SectionHeader {
            visible: root.filteredSystem.length > 0
            text: root.activeSource === "aur" ? Tr.tr("Tools & Services (%1)").arg(root.filteredSystem.length) : Tr.tr("Drivers, Libraries & Services (%1)").arg(root.filteredSystem.length)
        }

        Repeater {
            model: root.filteredSystem

            delegate: PackageUpdateRow {
                required property int index
                required property var modelData

                pkg: modelData
                first: index === 0
                last: index === root.filteredSystem.length - 1
            }
        }

        // Empty filter state
        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            visible: root.sourceList.length > 0 && root.filteredList.length === 0
            text: Tr.tr("No packages match \"%1\".").arg(searchField.text.trim())
            color: Colours.palette.outline
            font: Tokens.font.body.medium
            horizontalAlignment: Text.AlignHCenter
        }
    }

    component PackageUpdateRow: ConnectedRect {
        id: rowRoot

        required property var pkg
        readonly property bool isThisUpdating: SystemUpdates.updating && SystemUpdates.updatingTarget === pkg.name
        readonly property string resolvedIcon: pkg.iconName ? (Quickshell.iconPath(pkg.iconName, true) || "") : ""

        Layout.fillWidth: true
        implicitHeight: rowLayout.implicitHeight + Tokens.padding.medium * 2

        RowLayout {
            id: rowLayout

            anchors.fill: parent
            anchors.leftMargin: Tokens.padding.large
            anchors.rightMargin: Tokens.padding.large
            anchors.topMargin: Tokens.padding.medium
            anchors.bottomMargin: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            // Real app icon when available, fallback Material icon otherwise
            Item {
                implicitWidth: 28
                implicitHeight: 28

                Loader {
                    anchors.fill: parent
                    active: rowRoot.resolvedIcon !== ""

                    sourceComponent: IconImage {
                        anchors.fill: parent
                        asynchronous: true
                        mipmap: true
                        source: rowRoot.resolvedIcon
                    }
                }

                MaterialIcon {
                    anchors.centerIn: parent
                    visible: rowRoot.resolvedIcon === ""
                    text: rowRoot.pkg.isApp ? "apps" : (rowRoot.pkg.source === "aur" ? "build" : "memory")
                    color: rowRoot.pkg.isApp ? Colours.palette.primary : Colours.palette.secondary
                    fontStyle: Tokens.font.icon.medium
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: rowRoot.pkg.appName || rowRoot.pkg.name || ""
                        font: Tokens.font.body.medium
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: !!(rowRoot.pkg.appName && rowRoot.pkg.appName.toLowerCase() !== (rowRoot.pkg.name ?? "").toLowerCase())
                        text: `(${rowRoot.pkg.name})`
                        color: Colours.palette.outline
                        font: Tokens.font.label.small
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: !!rowRoot.pkg.downloadSize || !!rowRoot.pkg.installedSize
                        text: {
                            if (rowRoot.pkg.downloadSize)
                                return `· ${rowRoot.pkg.downloadSize}`;
                            if (rowRoot.pkg.installedSize)
                                return `· ~${rowRoot.pkg.installedSize}`;
                            return "";
                        }
                        color: Colours.palette.primary
                        font: Tokens.font.label.small
                    }

                    StyledText {
                        visible: !!rowRoot.pkg.repo
                        text: `[${rowRoot.pkg.repo}]`
                        color: Colours.palette.outline
                        font: Tokens.font.label.small
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: `${rowRoot.pkg.oldVersion} → ${rowRoot.pkg.newVersion}`
                    color: Colours.palette.onSurfaceVariant
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: !!(rowRoot.pkg.description)
                    text: rowRoot.pkg.description ?? ""
                    color: Colours.palette.outline
                    font: Tokens.font.label.small
                    elide: Text.ElideRight
                }
            }

            TextButton {
                text: rowRoot.isThisUpdating ? Tr.tr("Updating…") : Tr.tr("Update")
                type: rowRoot.pkg.isApp || rowRoot.pkg.source === "aur" ? TextButton.Filled : TextButton.Tonal
                disabled: root.updatesDisabled
                onClicked: SystemUpdates.updatePackage(rowRoot.pkg.name, rowRoot.pkg.source)
            }
        }
    }
}
