#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    vec4 parameters;
    vec4 accentColor;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 src = texture(source, qt_TexCoord0);
    if (src.a < 0.004) {
        fragColor = vec4(0.0);
        return;
    }

    float strength = clamp(parameters.x > 0.0 ? parameters.x : 0.75, 0.0, 2.0);
    float radius = clamp(parameters.y > 0.0 ? parameters.y : 2.5, 1.0, 10.0);
    vec2 px = radius / max(itemSize, vec2(1.0));

    float minA = 1.0;
    minA = min(minA, texture(source, clamp(qt_TexCoord0 + vec2(px.x, 0.0), 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 - vec2(px.x, 0.0), 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 + vec2(0.0, px.y), 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 - vec2(0.0, px.y), 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 + vec2(px.x, px.y) * 0.707, 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 - vec2(px.x, px.y) * 0.707, 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 + vec2(px.x, -px.y) * 0.707, 0.0, 1.0)).a);
    minA = min(minA, texture(source, clamp(qt_TexCoord0 + vec2(-px.x, px.y) * 0.707, 0.0, 1.0)).a);

    float rim = smoothstep(0.05, 0.95, 1.0 - minA);
    vec3 rgb = src.rgb / max(src.a, 1e-4);
    vec3 rimCol = mix(rgb, accentColor.rgb, clamp(rim * 0.52 * strength, 0.0, 0.85));

    fragColor = vec4(rimCol * src.a, src.a) * qt_Opacity;
}
