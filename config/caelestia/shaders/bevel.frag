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
    float radius = clamp(parameters.y > 0.0 ? parameters.y : 3.0, 1.0, 12.0);
    vec2 px = radius / max(itemSize, vec2(1.0));

    // Sample alpha around the current fragment to estimate the SDF edge normal
    float aL = texture(source, clamp(qt_TexCoord0 - vec2(px.x, 0.0), 0.0, 1.0)).a;
    float aR = texture(source, clamp(qt_TexCoord0 + vec2(px.x, 0.0), 0.0, 1.0)).a;
    float aU = texture(source, clamp(qt_TexCoord0 - vec2(0.0, px.y), 0.0, 1.0)).a;
    float aD = texture(source, clamp(qt_TexCoord0 + vec2(0.0, px.y), 0.0, 1.0)).a;

    // Also sample a tighter 1px ring for crisp specular hairline
    vec2 px1 = 1.25 / max(itemSize, vec2(1.0));
    float bL = texture(source, clamp(qt_TexCoord0 - vec2(px1.x, 0.0), 0.0, 1.0)).a;
    float bR = texture(source, clamp(qt_TexCoord0 + vec2(px1.x, 0.0), 0.0, 1.0)).a;
    float bU = texture(source, clamp(qt_TexCoord0 - vec2(0.0, px1.y), 0.0, 1.0)).a;
    float bD = texture(source, clamp(qt_TexCoord0 + vec2(0.0, px1.y), 0.0, 1.0)).a;

    // Gradient points inward toward solid panel interior
    vec2 grad = vec2(aR - aL, aD - aU);
    float edgeSoft = clamp(1.0 - min(min(aL, aR), min(aU, aD)), 0.0, 1.0);
    float edgeCrisp = clamp(1.0 - min(min(bL, bR), min(bU, bD)), 0.0, 1.0);

    // Light comes from top-left (-0.707, -0.707) -> inward normal facing bottom-right catches highlight
    vec2 lightDir = normalize(vec2(1.0, 1.0));
    float ndotl = dot(normalize(grad + vec2(1e-5)), lightDir);

    vec3 rgb = src.rgb / max(src.a, 1e-4);

    float hi = max(ndotl, 0.0) * (edgeSoft * 0.14 + edgeCrisp * 0.22) * strength;
    float sh = max(-ndotl, 0.0) * (edgeSoft * 0.16 + edgeCrisp * 0.10) * strength;

    rgb = clamp(rgb + vec3(hi) - vec3(sh), 0.0, 1.0);
    fragColor = vec4(rgb * src.a, src.a) * qt_Opacity;
}
