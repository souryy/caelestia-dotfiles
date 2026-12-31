pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.containers
import qs.components.controls
import qs.modules.launcher.items
import qs.modules.launcher.services

ColumnLayout {
    id: root

    required property SearchBar search
    required property ScreenState screenState

    readonly property alias count: listView.count
    readonly property alias currentItem: listView.currentItem
    property alias currentIndex: listView.currentIndex

    function incrementCurrentIndex(): void {
        listView.incrementCurrentIndex();
    }

    function decrementCurrentIndex(): void {
        listView.decrementCurrentIndex();
    }

    spacing: Tokens.spacing.small
    implicitHeight: header.implicitHeight + spacing + listView.implicitHeight

    // Compact header bar with Clear (unpinned) & Clear pins actions
    RowLayout {
        id: header

        Layout.fillWidth: true
        Layout.leftMargin: Tokens.padding.small
        Layout.rightMargin: Tokens.padding.small
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "content_paste"
            color: Colours.palette.primary
            fontStyle: Tokens.font.icon.medium
        }

        StyledText {
            Layout.fillWidth: true
            text: {
                const total = Clipboard.all.length;
                const pins = Clipboard.pinnedCount;
                if (pins > 0)
                    return Tr.tr("Clipboard · %1 items (%2 pinned)").arg(total).arg(pins);
                return Tr.tr("Clipboard · %1 items").arg(total);
            }
            font: Tokens.font.label.medium
            color: Colours.palette.onSurfaceVariant
            elide: Text.ElideRight
        }

        IconTextButton {
            visible: Clipboard.pinnedCount > 0
            icon: "keep_off"
            text: Tr.tr("Clear pins")
            type: TextButton.Tonal
            verticalPadding: Tokens.padding.extraSmall
            horizontalPadding: Tokens.padding.small
            font: Tokens.font.label.small
            onClicked: Clipboard.clearPins()
        }

        IconTextButton {
            visible: Clipboard.unpinnedCount > 0
            icon: "delete_sweep"
            text: Tr.tr("Clear")
            type: TextButton.Tonal
            verticalPadding: Tokens.padding.extraSmall
            horizontalPadding: Tokens.padding.small
            font: Tokens.font.label.small
            onClicked: Clipboard.clearUnpinned()
        }
    }

    StyledListView {
        id: listView

        Layout.fillWidth: true
        Layout.fillHeight: true

        model: ScriptModel {
            values: {
                const _all = Clipboard.all;
                return Clipboard.query(root.search.text);
            }
            onValuesChanged: listView.currentIndex = 0
        }

        spacing: Tokens.spacing.small
        orientation: Qt.Vertical
        implicitHeight: count > 0 ? (Tokens.sizes.launcher.itemHeight + spacing) * Math.min(Config.launcher.maxShown, count) - spacing : 0

        preferredHighlightBegin: 0
        preferredHighlightEnd: height
        highlightRangeMode: ListView.ApplyRange

        highlightFollowsCurrentItem: false
        highlight: StyledRect {
            radius: Tokens.rounding.large
            color: Colours.palette.onSurface
            opacity: 0.08

            y: listView.currentItem?.y ?? 0
            implicitWidth: listView.width
            implicitHeight: listView.currentItem?.implicitHeight ?? 0

            Behavior on y {
                Anim {}
            }
        }

        delegate: ClipboardItem {
            list: root
        }

        StyledScrollBar.vertical: StyledScrollBar {
            flickable: listView
        }
    }
}
