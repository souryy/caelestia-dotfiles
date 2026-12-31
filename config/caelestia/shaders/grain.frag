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

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void main() {
    vec4 src = texture(source, qt_TexCoord0);
    if (src.a < 0.004) {
        fragColor = vec4(0.0);
        return;
    }

    float strength = clamp(parameters.x > 0.0 ? parameters.x : 0.75, 0.0, 2.0);
    float radius = clamp(parameters.y > 0.0 ? parameters.y : 2.0, 1.0, 10.0);
    vec2 px = radius / max(itemSize, vec2(1.0));

    float minA = min(
        min(texture(source, clamp(qt_TexCoord0 + vec2(px.x, 0.0), 0.0, 1.0)).a,
            texture(source, clamp(qt_TexCoord0 - vec2(px.x, 0.0), 0.0, 1.0)).a),
        min(texture(source, clamp(qt_TexCoord0 + vec2(0.0, px.y), 0.0, 1.0)).a,
            texture(source, clamp(qt_TexCoord0 - vec2(0.0, px.y), 0.0, 1.0)).a)
    );
    float rim = clamp(1.0 - minA, 0.0, 1.0);

    vec2 pixelPos = floor(qt_TexCoord0 * itemSize);
    float n = (hash12(pixelPos) - 0.5) * 0.045 * strength;

    vec3 rgb = src.rgb / max(src.a, 1e-4);
    vec3 frosted = clamp(rgb + vec3(n) + vec3(rim * 0.14 * strength), 0.0, 1.0);

    fragColor = vec4(frosted * src.a, src.a) * qt_Opacity;
}
