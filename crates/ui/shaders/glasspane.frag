// A see-through ground (qml/glass/GlassPane.qml): one color, with round corners.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float corner;   // the radius of its corners, px
    vec2 size;      // px
    vec4 tint;
    vec4 around;    // outside the corners
};

void main() {
    vec2 q = abs(qt_TexCoord0 * size - size / 2.0) - size / 2.0 + corner;
    float out_px = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
    float cover = corner > 0.0 ? clamp(0.5 - out_px, 0.0, 1.0) : 1.0;
    fragColor = mix(around, tint, cover) * qt_Opacity;
}
