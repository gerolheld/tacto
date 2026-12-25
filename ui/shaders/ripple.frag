#version 440
// Точечная волна от места нажатия.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // 0..1 путь волны
    float strength;
    float cell;       // шаг точек в пикселях
    float radius;     // скругление подложки
    vec2 px;
    vec2 origin;
    vec4 tint;
};
void main() {
    vec2 p = qt_TexCoord0 * px;
    vec2 c = (floor(p / cell) + 0.5) * cell;
    float reach = length(max(origin, px - origin)) + cell * 4.0;
    float front = t * reach;
    float d = length(c - origin);
    float band = exp(-pow((d - front) / (cell * 2.6), 2.0));
    float size = 0.46 * cell * band;
    float dist = length(p - c) - size;
    float cover = (1.0 - smoothstep(-0.7, 0.7, dist)) * step(0.02, band);
    vec2 q = abs(p - px * 0.5) - (px * 0.5 - radius);
    float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    cover *= 1.0 - smoothstep(-1.0, 0.0, edge);
    float al = tint.a * cover * strength * (1.0 - t) * qt_Opacity;
    fragColor = vec4(tint.rgb * al, al);
}
