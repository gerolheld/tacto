#version 440
// Подложка виджета: форма с четырьмя своими углами, материал и свет, который идёт за курсором.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float kind;       // 0 гладкая, 1 перфорация, 2 металл с рёбрами, 3 только мягкая тень
    float lineW;
    float hot;        // 0..1: курсор рядом
    float pitch;
    float square;
    float reach;
    float feather;    // мягкий край тени
    vec2 px;
    vec2 cursor;
    vec4 radii;       // верх-лево, верх-право, низ-право, низ-лево
    vec4 base;
    vec4 line;
    vec4 ink;
};
float box(vec2 p, vec2 h) {
    float r = p.x < 0.0 ? (p.y < 0.0 ? radii.x : radii.w) : (p.y < 0.0 ? radii.y : radii.z);
    vec2 d = abs(p) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
void main() {
    vec2 p = qt_TexCoord0 * px;
    vec3 tone = base.rgb / max(base.a, 0.001);    // Qt передаёт цвет, уже умноженный на прозрачность
    float d = box(p - px * 0.5, px * 0.5);
    if (kind > 2.5) {
        float s = clamp(-d / feather, 0.0, 1.0), a = base.a * s * s * (3.0 - 2.0 * s) * qt_Opacity;
        fragColor = vec4(tone * a, a); return;
    }
    float near = hot * exp(-dot(p - cursor, p - cursor) / (reach * reach));
    vec3 col = tone;
    if (kind > 1.5) {
        col *= 1.09 - 0.18 * qt_TexCoord0.y;
        col *= 1.0 - 0.10 * smoothstep(0.35, 0.65, abs(fract(p.y / 5.0) - 0.5) * 2.0);
        col = mix(col, ink.rgb, near * 0.10);
    } else if (kind > 0.5) {
        vec2 c = (floor(p / pitch) + 0.5) * pitch, q = abs(p - c);
        float nd = hot * exp(-dot(c - cursor, c - cursor) / (reach * reach));
        float r = pitch * (0.17 + 0.13 * nd), dd = mix(length(q), max(q.x, q.y), square);
        float in_ = 1.0 - smoothstep(-pitch * 1.6, -pitch * 1.1, box(c - px * 0.5, px * 0.5));
        float m = (1.0 - smoothstep(r - 0.6, r + 0.6, dd)) * in_;
        col = mix(col, mix(col * mix(0.42, 0.82, step(0.5, dot(col, vec3(0.333)))), ink.rgb, nd * 0.75), m);
    } else col = mix(col, ink.rgb, near * 0.06);
    float e = 1.0 - smoothstep(lineW - 0.5, lineW + 0.5, -d);
    col = mix(col, mix(line.rgb, ink.rgb, near * 0.55), e * max(line.a, near * step(0.01, lineW)));
    float a = base.a * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
    fragColor = vec4(col * a, a);
}
