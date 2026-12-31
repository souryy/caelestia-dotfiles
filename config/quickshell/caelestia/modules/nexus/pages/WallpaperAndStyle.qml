pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Components
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.components.widgets
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    property bool advancedExpanded: false

    title: Tr.tr("Wallpaper & style")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.large

        ClipRect {
            id: wallWrapper

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: {
                const screen = root.nState.screen;
                return implicitHeight / screen.height * screen.width;
            }
            implicitHeight: {
                const screen = root.nState.screen;
                const cWidth = root.cappedWidth;
                return Math.min(Math.round(cWidth * 0.4), cWidth / screen.width * screen.height);
            }

            color: Colours.tPalette.surfaceContainer
            radius: Tokens.rounding.large

            Loader {
                anchors.centerIn: parent
                opacity: Config.background.wallpaperEnabled ? 0 : 1
                active: opacity > 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.extraSmall

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "hide_image"
                        color: Colours.palette.onSurfaceVariant
                        fontStyle: Tokens.font.icon.extraLarge
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Tr.tr("Wallpaper disabled")
                        color: Colours.palette.onSurfaceVariant
                        font: Tokens.font.body.large
                    }
                }

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }

            WallpaperImpl {
                anchors.fill: parent
                opacity: Config.background.wallpaperEnabled ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.SlowEffects
                    }
                }
            }
        }

        ButtonRow {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.small

            IconTextButton {
                icon: "wallpaper"
                text: Tr.tr("Wallpapers")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                disabled: !Config.background.wallpaperEnabled
                onClicked: root.nState.openSubPage(1) // Wallpaper page
            }

            IconTextButton {
                icon: "palette"
                text: Tr.tr("Colours")
                font: Tokens.font.body.large
                isRound: true
                shapeMorph: true
                type: IconTextButton.Tonal
                horizontalPadding: Tokens.padding.extraLarge
                verticalPadding: Tokens.padding.medium
                onClicked: root.nState.openSubPage(3) // Colours page
            }
        }

        ToggleRow {
            first: true
            text: Tr.tr("Display wallpaper")
            checked: Config.background.wallpaperEnabled
            onToggled: GlobalConfig.background.wallpaperEnabled = checked
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Transparency")
            // TRANSLATORS: %1/%2 = opacity values from 0 to 1 for the base surface and layered surfaces
            subtext: Tr.tr("Base %1, layers %2").arg(Tokens.transparency.base).arg(Tokens.transparency.layers)
            checked: Tokens.transparency.enabled
            onToggled: GlobalConfig.appearance.transparency.enabled = checked
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Shell blur")
            subtext: Tr.tr("Blur shell surfaces")
            disabled: !Tokens.transparency.enabled
            checked: Tokens.transparency.blurEnabled
            onToggled: GlobalConfig.appearance.transparency.blurEnabled = checked
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Window blur")
            subtext: Tr.tr("Enable Hyprland background blur")
            checked: WindowOpacity.blurEnabled
            onToggled: WindowOpacity.setBlurEnabled(checked)
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Dark theme")
            checked: Colours.mode === ColoursImpl.Dark
            onToggled: Colours.setMode(checked ? ColoursImpl.Dark : ColoursImpl.Light)
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Sync Telegram theme")
            subtext: Tr.tr("Auto-generate & live-update Telegram Desktop palette")
            checked: ThemeSyncConfig.telegram
            onToggled: ThemeSyncConfig.setOpt("telegram", checked)
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            text: Tr.tr("Sync Antigravity theme")
            subtext: Tr.tr("Auto-update Antigravity colors on scheme change")
            checked: ThemeSyncConfig.antigravity
            onToggled: ThemeSyncConfig.setOpt("antigravity", checked)
        }

        ToggleRow {
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing

            last: true
            text: Tr.tr("Sync Chromium theme")
            subtext: Tr.tr("Generate exact-color Chromium theme extension")
            checked: ThemeSyncConfig.chromium
            onToggled: ThemeSyncConfig.setOpt("chromium", checked)
        }

        // Collapsible Advanced settings (sliders + reset)
        RowButton {
            first: true
            last: !root.advancedExpanded
            icon: "tune"
            text: Tr.tr("Advanced settings")
            subtext: Tr.tr("Opacity and blur sliders")
            trailingIcon: root.advancedExpanded ? "expand_less" : "expand_more"
            onClicked: root.advancedExpanded = !root.advancedExpanded
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.extraSmall / 2 - parent.spacing
            spacing: Tokens.spacing.extraSmall / 2
            visible: root.advancedExpanded

            SliderRow {
                wheelEnabled: false
                icon: "opacity"
                label: Tr.tr("Shell base opacity")
                valueLabel: `${Math.round(Tokens.transparency.base * 100)}%`
                value: Tokens.transparency.base
                enabled: Tokens.transparency.enabled
                onMoved: v => GlobalConfig.appearance.transparency.base = Math.round(v * 100) / 100
            }

            SliderRow {
                wheelEnabled: false
                icon: "layers"
                label: Tr.tr("Shell layers opacity")
                valueLabel: `${Math.round(Tokens.transparency.layers * 100)}%`
                value: Tokens.transparency.layers
                enabled: Tokens.transparency.enabled
                onMoved: v => GlobalConfig.appearance.transparency.layers = Math.round(v * 100) / 100
            }

            SliderRow {
                wheelEnabled: false
                icon: "opacity"
                label: Tr.tr("Normal mode opacity")
                valueLabel: `${Math.round(WindowOpacity.normalOpacity * 100)}%`
                value: (WindowOpacity.normalOpacity - 0.5) / 0.5
                onMoved: v => WindowOpacity.setNormalOpacity(0.5 + 0.5 * v)
            }

            SliderRow {
                wheelEnabled: false
                icon: "gamepad"
                label: Tr.tr("Game mode opacity")
                valueLabel: `${Math.round(WindowOpacity.gameModeOpacity * 100)}%`
                value: (WindowOpacity.gameModeOpacity - 0.5) / 0.5
                onMoved: v => WindowOpacity.setGameModeOpacity(0.5 + 0.5 * v)
            }

            SliderRow {
                wheelEnabled: false
                icon: "blur_on"
                label: Tr.tr("Blur size")
                valueLabel: `${WindowOpacity.blurSize}`
                value: (WindowOpacity.blurSize - 1) / 19
                enabled: WindowOpacity.blurEnabled
                onMoved: v => WindowOpacity.setBlurSize(1 + Math.round(v * 19))
            }

            SliderRow {
                wheelEnabled: false
                icon: "blur_linear"
                label: Tr.tr("Blur passes")
                valueLabel: `${WindowOpacity.blurPasses}`
                value: (WindowOpacity.blurPasses - 1) / 4
                enabled: WindowOpacity.blurEnabled
                onMoved: v => WindowOpacity.setBlurPasses(1 + Math.round(v * 4))
            }

            RowButton {
                last: true
                icon: "restart_alt"
                text: Tr.tr("Reset to defaults")
                subtext: Tr.tr("Restore default opacity and blur values")
                onClicked: {
                    GlobalConfig.appearance.transparency.base = 0.85;
                    GlobalConfig.appearance.transparency.layers = 0.4;
                    WindowOpacity.resetDefaults();
                }
            }
        }
    }
}
