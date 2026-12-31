pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components
import qs.modules.launcher.services

Item {
    id: root

    required property var modelData
    required property var list
    property real maxColumnImgWidth: 320
    property bool selected: false

    readonly property bool isPinned: !!(modelData?.pinned)
    readonly property bool isActive: !!(modelData?.active)
    readonly property bool isImage: !!(modelData?.isImage)
    readonly property string thumbPath: modelData?.thumbPath ?? ""
    readonly property bool showImageOnly: isImage && thumbPath !== ""

    // Purely metadata-driven sizing (zero binding loops)
    readonly property real metaW: modelData?.imgWidth ?? 0
    readonly property real metaH: modelData?.imgHeight ?? 0
    readonly property real maxImgWidth: Math.max(120, maxColumnImgWidth - 84)
    readonly property real maxImgHeight: 130
    readonly property real imgScale: (metaW > 0 && metaH > 0) ? Math.min(1, maxImgWidth / metaW, maxImgHeight / metaH) : 1
    readonly property real displayImgWidth: (metaW > 0 && metaH > 0) ? Math.max(48, Math.round(metaW * imgScale)) : Math.round(maxImgWidth * 0.7)
    readonly property real displayImgHeight: (metaW > 0 && metaH > 0) ? Math.max(48, Math.round(metaH * imgScale)) : 140

    implicitHeight: showImageOnly ? (displayImgHeight + 12) : Math.max(40, textCol.implicitHeight + 12)

    anchors.left: parent?.left
    anchors.right: parent?.right

    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.large
        color: Colours.palette.onSurface
        opacity: root.selected ? 0.08 : 0
    }

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: {
            root.list.screenState.launcher = false;
            Clipboard.paste(root.modelData);
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.small
        anchors.rightMargin: Tokens.padding.small
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: Tokens.spacing.small

        // IMAGE ROW: uncropped proportional preview capped at 200px height
        Item {
            visible: root.showImageOnly
            Layout.fillWidth: true
            Layout.preferredHeight: root.displayImgHeight

            ClipRect {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: root.displayImgWidth
                height: root.displayImgHeight
                radius: Tokens.rounding.medium
                color: Colours.tPalette.surfaceContainer

                Image {
                    anchors.fill: parent
                    source: root.thumbPath
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: true
                    smooth: true
                    mipmap: true
                    sourceSize.width: 480
                    sourceSize.height: 320
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: "transparent"
                    border.width: root.isActive ? 2 : 0
                    border.color: Colours.palette.primary
                }

                StyledRect {
                    visible: root.isPinned
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 6
                    implicitWidth: 20
                    implicitHeight: 20
                    radius: Tokens.rounding.full
                    color: Colours.palette.primaryContainer

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: "keep"
                        fill: 1
                        color: Colours.palette.onPrimaryContainer
                        fontStyle: Tokens.font.icon.builders.small.scale(0.85).build()
                    }
                }
            }
        }

        // TEXT ROW: compact icon + up to 4 tight lines of smaller text
        MaterialIcon {
            visible: !root.showImageOnly
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 1
            text: root.isPinned ? "keep" : root.isImage ? "image" : "content_paste"
            fill: root.isPinned || root.isActive ? 1 : 0
            color: root.isPinned ? Colours.palette.primary : root.isActive ? Colours.palette.secondary : Colours.palette.onSurfaceVariant
            fontStyle: Tokens.font.icon.medium
        }

        ColumnLayout {
            id: textCol

            visible: !root.showImageOnly
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: root.modelData?.preview ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.onSurface
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 4
                elide: Text.ElideRight
                lineHeight: 1.06
            }

            StyledText {
                visible: root.isPinned || root.isActive
                Layout.fillWidth: true
                text: root.isPinned && root.isActive ? "Pinned · Active" : root.isPinned ? "Pinned" : "Active"
                font: Tokens.font.label.small
                color: root.isPinned ? Colours.palette.primary : Colours.palette.secondary
                elide: Text.ElideRight
            }
        }

        // Right-side Pin & Delete controls
        RowLayout {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: root.showImageOnly ? 2 : 0
            spacing: 2

            StyledRect {
                implicitWidth: 26
                implicitHeight: 26
                radius: Tokens.rounding.full
                color: root.isPinned ? Colours.palette.primaryContainer : (pinMouse.containsMouse ? Colours.tPalette.surfaceContainerHighest : "transparent")

                MaterialIcon {
                    anchors.centerIn: parent
                    text: root.isPinned ? "keep_off" : "keep"
                    fill: root.isPinned ? 1 : 0
                    color: root.isPinned ? Colours.palette.onPrimaryContainer : Colours.palette.onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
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

            StyledRect {
                implicitWidth: 26
                implicitHeight: 26
                radius: Tokens.rounding.full
                color: delMouse.containsMouse ? Colours.palette.errorContainer : "transparent"

                MaterialIcon {
                    anchors.centerIn: parent
                    text: "delete"
                    color: delMouse.containsMouse ? Colours.palette.onErrorContainer : Colours.palette.onSurfaceVariant
                    fontStyle: Tokens.font.icon.small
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
}
