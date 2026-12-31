pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Scheme
import Caelestia.Shaders

QtObject {
    id: root

    required property url shader
    required property list<real> parameters

    readonly property bool enabled: shader.toString() !== "" && !failed
    property bool failed: false

    readonly property Component effect: ShaderEffect {
        readonly property vector2d itemSize: Qt.vector2d(width, height)
        readonly property vector4d parameters: Qt.vector4d(root.parameters[0] ?? 0, root.parameters[1] ?? 0, root.parameters[2] ?? 0, root.parameters[3] ?? 0)
        readonly property vector4d accentColor: Qt.vector4d(Colours.palette.primary.r, Colours.palette.primary.g, Colours.palette.primary.b, 1.0)

        vertexShader: Shaders.passthrough
        fragmentShader: root.shader

        onStatusChanged: {
            if (status !== ShaderEffect.Error)
                return;

            // Disabling the layer destroys this effect. Defer until the handler returns.
            const path = root.shader;
            Qt.callLater(() => {
                if (root.shader === path)
                    root.failed = true;
            });
        }
    }

    onShaderChanged: failed = false
}
