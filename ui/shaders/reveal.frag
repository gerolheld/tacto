#version 440
// Новая картинка проступает точками от места нажатия, точки растут и сливаются.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float cell;
    float square;     // 1: квадратные точки, 0: круглые
    vec2 px;
    vec2 origin;      // в пикселях
};
layout(binding = 1) uniform sampler2D from;
layout(binding = 2) uniform sampler2D to;
void main() {
    vec2 p = qt_TexCoord0 * px, c = (floor(p / cell) + 0.5) * cell, q = abs(p - c) / cell;
    float reach = length(max(origin, px - origin));
    float k = clamp(progress * 1.7 - 0.7 * length(c - origin) / reach, 0.0, 1.0);
    k = k * k * (3.0 - 2.0 * k);
    float d = mix(length(q), max(q.x, q.y), square), r = k * mix(0.74, 0.52, square), aa = 0.9 / cell;
    float m = k <= 0.0 ? 0.0 : 1.0 - smoothstep(r - aa, r + aa, d);
    // кромка волны чуть сдвигает старую картинку, как будто её подтолкнули
    vec2 dir = normalize(c - origin + 0.001) * k * (1.0 - k) * 14.0 / px;
    fragColor = mix(texture(from, qt_TexCoord0 - dir), texture(to, qt_TexCoord0 - dir * 0.5), m) * qt_Opacity;
}
