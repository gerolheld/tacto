#version 440
// Звук точками. mode 0: столбики снизу, 1: от середины, 2: кругом. Точка растёт вместе с громкостью, вершины красные.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float mode;
    float pitch;
    float square;
    float big;
    float push;       // 0..1: курсор над полем
    float hole;       // радиус середины, px
    float pulse;      // 0..1: волна от удара, 1 значит прошла
    vec2 px;
    vec2 cursor;
    vec4 ink;
    vec4 accent;
    vec4 off;
};
layout(binding = 1) uniform sampler2D wave;   // r: полоса, g: её вершина
const float TAU = 6.28318531;
// Картинка читается без сглаживания, поэтому соседние полосы плавно смешиваются здесь
vec2 tx(float i) { return texture(wave, vec2((min(i, 31.0) + 0.5) / 32.0, 0.5)).rg; }
vec2 at(float x) { float f = clamp(x, 0.0, 1.0) * 31.0, i = floor(f); return mix(tx(i), tx(i + 1.0), smoothstep(0.0, 1.0, f - i)); }
void main() {
    vec2 q; float lit, tall, yb; vec2 v; float extra = 0.0, base = 0.0, high;
    if (mode < 1.5) {
        vec2 n = floor(px / pitch), p = qt_TexCoord0 * px - (px - n * pitch) * 0.5, cell = floor(p / pitch), c = (cell + 0.5) * pitch;
        if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= n.x || cell.y >= n.y) { fragColor = vec4(0.0); return; }
        q = p - c; v = at((cell.x + 0.5) / n.x);
        float up = mode < 0.5 ? 1.0 - cursor.y / px.y : abs(cursor.y / px.y - 0.5) * 2.0, dx = (c.x - cursor.x) / 52.0;
        v.r = max(v.r, push * clamp(up, 0.12, 1.0) * exp(-dx * dx));
        high = mode < 0.5 ? n.y - 1.0 : (n.y - 1.0) * 0.5; yb = mode < 0.5 ? n.y - 1.0 - cell.y : abs(cell.y - high);
        base = yb < 0.75 ? 0.5 : 0.0;
    } else {
        vec2 p = (qt_TexCoord0 - 0.5) * px; float last = floor(min(px.x, px.y) * 0.5 / pitch - 0.5), ring = floor(length(p) / pitch + 0.5), first = ceil(hole / pitch);
        if (ring > last || ring < first) { fragColor = vec4(0.0); return; }
        float n = max(1.0, floor(TAU * ring + 0.5)), st = TAU / n, a = floor(atan(p.y, p.x) / st + 0.5) * st;
        vec2 dir = vec2(cos(a), sin(a)), c = dir * ring * pitch; q = p - c; q = vec2(dot(q, dir), dot(q, vec2(-dir.y, dir.x)));
        v = at(acos(clamp(dir.y, -1.0, 1.0)) / 3.14159265);
        high = last - first; yb = ring - first; base = yb < 0.5 ? 0.5 : 0.0;
        float far = distance(c, cursor - px * 0.5) / 40.0, w = (yb - pulse * high * 1.15) / 1.1;
        extra = push * exp(-far * far) + (1.0 - pulse) * 0.6 * exp(-w * w);
    }
    tall = v.r * high; lit = clamp(max(clamp(tall - yb + 0.55, 0.0, 1.0) * step(0.02, v.r), extra), 0.0, 1.0);
    float peak = step(0.05, v.g) * step(abs(floor(v.g * high + 0.5) - yb), 0.5) * step(0.5, yb);
    lit = max(max(lit, base), peak);
    float r = pitch * 0.5 * mix(0.26, big, lit), d = mix(length(q), max(abs(q.x), abs(q.y)), square);
    vec4 col = mix(off, mix(ink, accent, peak), smoothstep(0.0, 0.35, lit));
    float al = (1.0 - smoothstep(r - 0.6, r + 0.6, d)) * col.a * qt_Opacity;
    fragColor = vec4(col.rgb * al, al);
}
