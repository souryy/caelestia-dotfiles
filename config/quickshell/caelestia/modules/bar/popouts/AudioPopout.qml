pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.utils

ColumnLayout {
    id: root

    required property PopoutState popouts

    width: 280
    spacing: Tokens.spacing.small

    // Header + Master volume
    RowLayout {
        Layout.topMargin: Tokens.padding.medium
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MouseArea {
            implicitWidth: masterIcon.implicitWidth + 4
            implicitHeight: masterIcon.implicitHeight + 4
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (Audio.sink?.ready && Audio.sink?.audio)
                    Audio.sink.audio.muted = !Audio.muted;
            }

            MaterialIcon {
                id: masterIcon

                anchors.centerIn: parent
                text: Audio.muted || Audio.volume <= 0 ? "volume_off" : Audio.volume < 0.5 ? "volume_down" : "volume_up"
                color: Audio.muted ? Colours.palette.error : Colours.palette.primary
                fontStyle: Tokens.font.icon.medium
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Audio")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        StyledText {
            text: Audio.muted ? Tr.tr("Muted") : `${Math.round(Audio.volume * 100)}%`
            color: Colours.palette.onSurfaceVariant
            font: Tokens.font.body.small
        }
    }

    CustomMouseArea {
        Layout.fillWidth: true
        implicitHeight: 20

        onWheel: event => {
            if (event.angleDelta.y > 0)
                Audio.incrementVolume();
            else if (event.angleDelta.y < 0)
                Audio.decrementVolume();
        }

        StyledSlider {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: parent.implicitHeight

            value: Audio.volume
            to: GlobalConfig.services.maxVolume
            onInteraction: value => Audio.setVolume(value)
        }
    }

    // Per-app PipeWire volume mixer (real user apps only)
    StyledText {
        Layout.topMargin: Tokens.spacing.small
        visible: Audio.streams.length > 0
        text: Tr.tr("Apps")
        color: Colours.palette.onSurfaceVariant
        font: Tokens.font.body.small
    }

    Repeater {
        model: ScriptModel {
            values: [...Audio.streams]
        }

        delegate: ColumnLayout {
            id: appRow

            required property PwNode modelData

            readonly property real streamVol: modelData?.audio?.volume ?? 0
            readonly property bool streamMuted: !!modelData?.audio?.muted

            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                MouseArea {
                    implicitWidth: muteIcon.implicitWidth + 2
                    implicitHeight: muteIcon.implicitHeight + 2
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Audio.setStreamMuted(appRow.modelData, !appRow.streamMuted)

                    MaterialIcon {
                        id: muteIcon

                        anchors.centerIn: parent
                        text: appRow.streamMuted || appRow.streamVol <= 0 ? "volume_off" : appRow.streamVol < 0.5 ? "volume_down" : "volume_up"
                        color: appRow.streamMuted ? Colours.palette.error : Colours.palette.secondary
                        fontStyle: Tokens.font.icon.small
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Audio.getStreamName(appRow.modelData)
                    font: Tokens.font.body.small
                    color: appRow.streamMuted ? Colours.palette.outline : Colours.palette.onSurface
                    elide: Text.ElideRight
                }

                StyledText {
                    text: appRow.streamMuted ? Tr.tr("Muted") : `${Math.round(appRow.streamVol * 100)}%`
                    font: Tokens.font.label.small
                    color: Colours.palette.outline
                }
            }

            CustomMouseArea {
                Layout.fillWidth: true
                implicitHeight: 16

                onWheel: event => {
                    const step = GlobalConfig.services.audioIncrement;
                    const next = event.angleDelta.y > 0 ? appRow.streamVol + step : appRow.streamVol - step;
                    Audio.setStreamVolume(appRow.modelData, next);
                }

                StyledSlider {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: parent.implicitHeight

                    value: appRow.streamVol
                    to: GlobalConfig.services.maxVolume
                    enabled: !appRow.streamMuted
                    onInteraction: v => Audio.setStreamVolume(appRow.modelData, v)
                }
            }
        }
    }

    // Compact Output devices
    StyledText {
        Layout.topMargin: Tokens.spacing.small
        text: Tr.trCtx("Output", "audio output device")
        color: Colours.palette.onSurfaceVariant
        font: Tokens.font.body.small
    }

    Repeater {
        model: Audio.sinks

        delegate: DeviceRow {
            required property PwNode modelData

            active: Audio.sink?.id === modelData.id
            label: modelData.description || modelData.name
            onSelected: Audio.setAudioSink(modelData)
        }
    }

    // Compact Input devices
    StyledText {
        Layout.topMargin: Tokens.spacing.small
        visible: Audio.sources.length > 0
        text: Tr.trCtx("Input", "audio input device")
        color: Colours.palette.onSurfaceVariant
        font: Tokens.font.body.small
    }

    Repeater {
        model: Audio.sources

        delegate: DeviceRow {
            required property PwNode modelData

            active: Audio.source?.id === modelData.id
            label: modelData.description || modelData.name
            onSelected: Audio.setAudioSource(modelData)
        }
    }

    IconTextButton {
        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.small
        Layout.bottomMargin: Tokens.padding.small
        inactiveColour: Colours.palette.primaryContainer
        inactiveOnColour: Colours.palette.onPrimaryContainer
        verticalPadding: Tokens.padding.extraSmall
        text: Tr.tr("Open settings")
        icon: "settings"

        onClicked: root.popouts.detachRequested("audio")
    }

    component DeviceRow: Item {
        id: devRow

        required property bool active
        required property string label
        signal selected

        Layout.fillWidth: true
        implicitHeight: rowContent.implicitHeight + 6

        StateLayer {
            radius: Tokens.rounding.small
            onClicked: devRow.selected()
        }

        RowLayout {
            id: rowContent

            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: devRow.active ? "radio_button_checked" : "radio_button_unchecked"
                color: devRow.active ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.small
            }

            StyledText {
                Layout.fillWidth: true
                text: devRow.label
                font: Tokens.font.body.small
                color: devRow.active ? Colours.palette.primary : Colours.palette.onSurface
                elide: Text.ElideRight
            }
        }
    }
}
