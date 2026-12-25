#version 440
// Фон из точек. Волна от смены стола проходит по полю и гаснет.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // 0..1 путь волны, 1: покой
    float cell;
    float square;
    float size;       // доля ячейки в покое
    vec2 px;
    vec2 origin;
    vec4 base;
    vec4 dot_;
    vec4 hot;
};
void main() {
    vec2 p = qt_TexCoord0 * px, c = (floor(p / cell) + 0.5) * cell, q = abs(p - c) / cell;
    float dist = length(c - origin), front = t * (length(px) + cell * 10.0);
    float w = t >= 1.0 ? 0.0 : exp(-pow((dist - front) / (cell * 5.0), 2.0)) * (1.0 - t);
    float shade = 0.55 + 0.45 * smoothstep(0.0, 1.0, length((c - px * 0.5) / px));   // к середине точки тише
    float r = 0.5 * size * (shade + w * 2.4), aa = 0.8 / cell;
    float d = mix(length(q), max(q.x, q.y), square);
    float m = 1.0 - smoothstep(r - aa, r + aa, d);
    vec4 col = mix(dot_, hot, clamp(w * 1.3 - 0.35, 0.0, 1.0));
    fragColor = vec4(mix(base.rgb, col.rgb, m * clamp(col.a * shade + w, 0.0, 1.0)), 1.0) * qt_Opacity;
}
