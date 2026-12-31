import QtQuick
import Quickshell
import Caelestia.Scheme
import qs.services

Scope {
    id: root

    Component.onCompleted: ThemeSyncConfig.sync()

    Connections {
        function onSchemeChanged(): void {
            ThemeSyncConfig.sync();
        }

        function onFlavourChanged(): void {
            ThemeSyncConfig.sync();
        }

        function onModeChanged(): void {
            ThemeSyncConfig.sync();
        }

        target: Colours
    }

    Connections {
        function onPrimaryChanged(): void {
            ThemeSyncConfig.sync();
        }

        function onBackgroundChanged(): void {
            ThemeSyncConfig.sync();
        }

        target: Colours.palette
    }
}
