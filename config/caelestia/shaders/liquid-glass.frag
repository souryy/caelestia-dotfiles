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

float sampleAlpha(vec2 uv) {
    return texture(source, clamp(uv, 0.0, 1.0)).a;
}

void main() {
    vec4 src = texture(source, qt_TexCoord0);
    if (src.a < 0.004) {
        fragColor = vec4(0.0);
        return;
    }

    float strength = clamp(parameters.x > 0.0 ? parameters.x : 0.8, 0.0, 2.0);
    float widthPx = clamp(parameters.y > 0.0 ? parameters.y : 3.5, 1.0, 12.0);
    vec2 invSize = 1.0 / max(itemSize, vec2(1.0));

    // Three concentric alpha rings to approximate signed distance inside the curved panel
    vec2 r1 = (widthPx * 0.45) * invSize;
    vec2 r2 = (widthPx * 1.15) * invSize;
    vec2 r3 = (widthPx * 2.40) * invSize;

    float a1L = sampleAlpha(qt_TexCoord0 - vec2(r1.x, 0.0));
    float a1R = sampleAlpha(qt_TexCoord0 + vec2(r1.x, 0.0));
    float a1U = sampleAlpha(qt_TexCoord0 - vec2(0.0, r1.y));
    float a1D = sampleAlpha(qt_TexCoord0 + vec2(0.0, r1.y));

    float a2L = sampleAlpha(qt_TexCoord0 - vec2(r2.x, 0.0));
    float a2R = sampleAlpha(qt_TexCoord0 + vec2(r2.x, 0.0));
    float a2U = sampleAlpha(qt_TexCoord0 - vec2(0.0, r2.y));
    float a2D = sampleAlpha(qt_TexCoord0 + vec2(0.0, r2.y));

    float a3L = sampleAlpha(qt_TexCoord0 - vec2(r3.x, 0.0));
    float a3R = sampleAlpha(qt_TexCoord0 + vec2(r3.x, 0.0));
    float a3U = sampleAlpha(qt_TexCoord0 - vec2(0.0, r3.y));
    float a3D = sampleAlpha(qt_TexCoord0 + vec2(0.0, r3.y));

    // Inward edge normal from smoothed multi-ring gradient
    vec2 grad = vec2((a1R - a1L) + 0.7 * (a2R - a2L) + 0.4 * (a3R - a3L),
                     (a1D - a1U) + 0.7 * (a2D - a2U) + 0.4 * (a3D - a3U));
    float gradLen = length(grad);
    vec2 normal = gradLen > 1e-4 ? (grad / gradLen) : vec2(0.0, 1.0);

    // Edge bands: razor-thin outer Fresnel rim + broader curved lens refraction band
    float rimTight = clamp(1.0 - min(min(a1L, a1R), min(a1U, a1D)), 0.0, 1.0);
    float rimMid   = clamp(1.0 - min(min(a2L, a2R), min(a2U, a2D)), 0.0, 1.0);
    float rimWide  = clamp(1.0 - min(min(a3L, a3R), min(a3U, a3D)), 0.0, 1.0);

    // Dual light sources (top-left primary specular + subtle bottom-right bounce like Apple Liquid Glass)
    vec2 keyLight = normalize(vec2(0.75, 0.85));
    vec2 bounceLight = normalize(vec2(-0.65, -0.75));
    float specKey = pow(max(dot(normal, keyLight), 0.0), 1.6);
    float specBounce = pow(max(dot(normal, bounceLight), 0.0), 2.2);

    vec3 rgb = src.rgb / max(src.a, 1e-4);

    // Subtle glass refraction tint + cool/accent chromatic dispersion along the curved rim
    vec3 glassTint = mix(vec3(0.92, 0.97, 1.0), accentColor.rgb, 0.32);
    vec3 chromaticShift = vec3(
        rimTight * max(normal.x, 0.0) * 0.08,
        rimMid * 0.04,
        rimTight * max(-normal.x, 0.0) * 0.10
    ) * strength;

    // Bright crisp liquid rim + soft internal glass glow + gentle inner depth contrast
    float glossyEdge = (rimTight * (0.28 + 0.38 * specKey) + rimMid * (0.10 + 0.18 * specKey + 0.10 * specBounce)) * strength;
    float innerSheen = rimWide * (0.04 + 0.06 * specKey) * strength;
    float innerDepth = (1.0 - rimTight) * rimMid * max(-dot(normal, keyLight), 0.0) * 0.08 * strength;

    rgb = rgb + glassTint * (glossyEdge + innerSheen) + chromaticShift - vec3(innerDepth);
    rgb = clamp(rgb, 0.0, 1.0);

    fragColor = vec4(rgb * src.a, src.a) * qt_Opacity;
}
