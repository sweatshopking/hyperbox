// The aurora behind the navigation (qml/glass/Aurora.qml): three soft bands over the ground color,
// in the window's coordinates, so the rail and the sidebar show one picture. It does not move.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 area;      // this item in the window: x, y, width, height
    vec2 field;     // the size of the whole picture, px
    vec4 ground;
    vec4 bandA;
    vec4 bandB;
    vec4 bandC;
    float strength;
    float corner;   // the radius of its corners, px
    float limit;    // the luminance the text on it allows
    float lightGround;
    float solid;    // below 1 on glass
    float cuts;     // 1: nothing under this item stays, so its corners are painted here
    vec4 around;    // the color outside the corners then
};

float luminance(vec3 linear) { return dot(linear, vec3(0.2126, 0.7152, 0.0722)); }

// Leans a color too close to the text's back to the ground, just far enough.
vec3 readable(vec3 c) {
    vec3 a = pow(max(ground.rgb, 0.0), vec3(2.2)), b = pow(max(c, 0.0), vec3(2.2));
    float la = luminance(a), lb = luminance(b);
    bool past = lightGround > 0.5 ? lb < limit : lb > limit;
    if (!past || abs(lb - la) < 0.0001) return c;
    return pow(mix(a, b, clamp((limit - la) / (lb - la), 0.0, 1.0)), vec3(1.0 / 2.2));
}

float band(vec2 p, float at, float tilt, float wave, float width) {
    float y = at + tilt * p.x + 0.05 * sin(p.x * wave + at * 9.0);
    float d = (p.y - y) / width;
    return exp(-d * d);
}

void main() {
    vec2 p = (area.xy + qt_TexCoord0 * area.zw) / field;
    vec3 c = ground.rgb;
    c = mix(c, bandB.rgb, strength * 0.80 * band(p, 0.86, -0.35, 5.0, 0.26));
    c = mix(c, bandA.rgb, strength * band(p, 0.10, 0.45, 4.0, 0.22));
    c = mix(c, bandC.rgb, strength * 0.55 * band(p, 0.38, 0.60, 6.0, 0.10));
    c = readable(c);
    // Half a step of noise, so the long gradients show no bands.
    float n = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    vec2 q = abs(qt_TexCoord0 * area.zw - area.zw / 2.0) - area.zw / 2.0 + corner;
    float out_px = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
    float cover = corner > 0.0 ? clamp(0.5 - out_px, 0.0, 1.0) : 1.0;
    fragColor = (vec4(c + n / 255.0, 1.0) * solid * cover + around * (1.0 - cover) * cuts) * qt_Opacity;
}
