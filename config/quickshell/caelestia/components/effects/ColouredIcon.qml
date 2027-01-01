pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import Caelestia.Multimedia

IconImage {
    id: root

    required property color colour

    // Keep KIconLoader requests on the GUI thread.
    asynchronous: !root.source.toString().startsWith("image://icon/")

    layer.enabled: true
    layer.effect: Colouriser {
        sourceColor: analyser.dominantColour
        colorizationColor: root.colour

        VisualAnalyser {
            id: analyser

            source: root.status === Image.Ready ? root.source : ""
        }
    }
}
