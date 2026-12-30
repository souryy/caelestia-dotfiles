pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.Scheme
import qs.components

Item {
    id: root

    required property var modelData
    required property var list

    implicitHeight: Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: root.list.screenState.launcher = false
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.topMargin: Tokens.padding.small
        anchors.bottomMargin: Tokens.padding.small
        spacing: Tokens.spacing.medium

        MaterialIcon {
            id: icon
            Layout.alignment: Qt.AlignVCenter
            text: root.modelData?.icon ?? "keyboard"
            color: Colours.palette.onSurfaceVariant
            fontStyle: Tokens.font.icon.builders.large.scale(1.15).build()
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: root.modelData?.desc ?? ""
                font: Tokens.font.body.medium
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: root.modelData?.cat ?? ""
                font: Tokens.font.body.small
                color: Colours.palette.outline
                elide: Text.ElideRight
            }
        }

        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Repeater {
                model: root.modelData?.combos ?? []

                delegate: Row {
                    id: comboRow
                    required property var modelData
                    required property int index
                    spacing: 3

                    StyledText {
                        visible: comboRow.index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "/"
                        font: Tokens.font.body.small
                        color: Colours.palette.outline
                    }

                    Repeater {
                        model: comboRow.modelData ?? []

                        delegate: Row {
                            id: keyWrap
                            required property string modelData
                            required property int index
                            spacing: 3

                            StyledText {
                                visible: keyWrap.index > 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+"
                                font: Tokens.font.body.small
                                color: Colours.palette.outline
                            }

                            StyledRect {
                                implicitWidth: Math.max(22, keyLabel.implicitWidth + 12)
                                implicitHeight: 24
                                radius: Tokens.rounding.small
                                color: Colours.tPalette.surfaceContainer

                                StyledText {
                                    id: keyLabel
                                    anchors.centerIn: parent
                                    text: keyWrap.modelData
                                    font.family: "JetBrainsMono NF"
                                    font.pixelSize: 11
                                    color: Colours.palette.onSurface
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
