pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.modules.launcher.services

Item {
    id: root

    required property var modelData
    required property var list

    readonly property bool isPinned: !!(modelData?.pinned)
    readonly property bool isImage: !!(modelData?.isImage)

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            Clipboard.copy(root.modelData);
            root.list.screenState.launcher = false;
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.small
        anchors.topMargin: Tokens.padding.small
        anchors.bottomMargin: Tokens.padding.small
        spacing: Tokens.spacing.medium

        MaterialIcon {
            Layout.alignment: Qt.AlignVCenter
            text: root.isPinned ? "keep" : root.isImage ? "image" : "content_paste"
            fill: root.isPinned ? 1 : 0
            color: root.isPinned ? Colours.palette.primary : root.isImage ? Colours.palette.tertiary : Colours.palette.onSurfaceVariant
            fontStyle: Tokens.font.icon.builders.large.scale(1.1).build()
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.modelData?.preview ?? ""
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: root.modelData?.subtext ?? ""
                font: Tokens.font.body.small
                color: root.isPinned ? Colours.palette.primary : Colours.palette.outline
                elide: Text.ElideRight
            }
        }

        // Pin / Unpin button
        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 32
            implicitHeight: 32
            radius: Tokens.rounding.full
            color: root.isPinned ? Colours.palette.primaryContainer : (pinMouse.containsMouse ? Colours.tPalette.surfaceContainerHighest : "transparent")

            MaterialIcon {
                anchors.centerIn: parent
                text: root.isPinned ? "keep_off" : "keep"
                fill: root.isPinned ? 1 : 0
                color: root.isPinned ? Colours.palette.onPrimaryContainer : Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            MouseArea {
                id: pinMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true;
                    Clipboard.togglePin(root.modelData);
                }
            }
        }

        // Delete button
        StyledRect {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 32
            implicitHeight: 32
            radius: Tokens.rounding.full
            color: delMouse.containsMouse ? Colours.palette.errorContainer : "transparent"

            MaterialIcon {
                anchors.centerIn: parent
                text: "delete"
                color: delMouse.containsMouse ? Colours.palette.onErrorContainer : Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            MouseArea {
                id: delMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    mouse.accepted = true;
                    Clipboard.remove(root.modelData);
                }
            }
        }
    }
}
