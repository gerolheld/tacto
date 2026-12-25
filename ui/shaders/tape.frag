#version 440
// Кассета из точек: корпус, окно и две катушки. Плёнка переходит с левой на правую, дорожки крутятся вместе с катушкой.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pitch;
    float square;
    float big;
    float played;     // 0..1
    float hub;        // радиус втулки, px
    float full;       // радиус полной катушки, px
    float turnA;      // радианы
    float turnB;
    float push;
    vec2 px;
    vec2 spotA;      // центры катушек
    vec2 spotB;
    vec2 cursor;
    vec4 ink;
    vec4 accent;
};
const float TAU = 6.28318531;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float mark(vec2 q, float r) { return 1.0 - smoothstep(r - 0.6, r + 0.6, mix(length(q), max(abs(q.x), abs(q.y)), square)); }
// Катушка: x сила точки, y красная ли. wound: докуда намотано
vec2 reel(vec2 p, float turn, float wound) {
    float s = pitch * 0.62, ring = floor(length(p) / s + 0.5), rad = ring * s, last = floor(wound / s);
    if (ring < 1.0 || ring > last) return vec2(0.0);
    float n = max(6.0, floor(TAU * ring + 0.5)), st, a, v, red = 0.0;
    if (rad < hub) {                       // втулка: шесть зубцов
        if (rad < hub * 0.42) return vec2(0.0);
        n = 6.0; st = TAU / n; a = floor((atan(p.y, p.x) - turn) / st + 0.5) * st + turn; v = 1.0; red = step(abs(floor((atan(p.y, p.x) - turn) / st + 0.5) - 0.0), 0.5);
    } else {
        st = TAU / n; float idx = floor((atan(p.y, p.x) - turn) / st + 0.5); a = idx * st + turn;
        v = 0.30 + 0.55 * pow(abs(cos(a - 0.75)), 8.0) + 0.45 * step(0.95, hash(vec2(ring, mod(idx, n))));      // блик стоит, царапины едут
        if (ring > last - 0.5) v = max(v, 0.75);
    }
    vec2 dir = vec2(cos(a), sin(a)), q = p - dir * rad; q = vec2(dot(q, dir), dot(q, vec2(-dir.y, dir.x)));
    return vec2(mark(q, s * 0.5 * mix(0.40, big, v)) * mix(0.5, 1.0, v), red);
}
void main() {
    vec2 p = qt_TexCoord0 * px;
    float a2 = full * full - hub * hub, ra = sqrt(hub * hub + (1.0 - played) * a2), rb = sqrt(hub * hub + played * a2);
    vec2 a = reel(p - spotA, turnA, ra), b = reel(p - spotB, turnB, rb); float v = a.x, red = a.y; if (b.x > v) { v = b.x; red = b.y; }
    // Корпус и плёнка внизу лежат на общей сетке
    vec2 n = floor(px / pitch), o = (px - n * pitch) * 0.5, cell = floor((p - o) / pitch), c = o + (cell + 0.5) * pitch, m = n - 1.0;
    if (cell.x >= 0.0 && cell.y >= 0.0 && cell.x <= m.x && cell.y <= m.y) {
        vec2 e = min(cell, m - cell); float cut = step(2.5, e.x + e.y), rim = (e.x < 0.5 || e.y < 0.5 || e.x + e.y < 3.5) ? cut : 0.0, k = rim * 0.62, r2 = 0.0;
        float far = distance(c, cursor) / 46.0; k = max(k, rim * push * exp(-far * far));
        // Дорожка плёнки под катушками: сыгранная часть горит
        if (abs(m.y - cell.y - 2.0) < 0.5 && c.x > spotA.x - full * 0.5 && c.x < spotB.x + full * 0.5) { float t = (c.x - spotA.x + full * 0.5) / (spotB.x - spotA.x + full); k = t < played ? 1.0 : 0.26; r2 = step(abs(t - played), 0.5 * pitch / (spotB.x - spotA.x + full)); k = max(k, r2); }
        float g = k > 0.0 ? mark(p - c, pitch * 0.5 * mix(0.26, big, k)) * mix(0.35, 1.0, k) : 0.0;
        if (g > v) { v = g; red = r2; }
    }
    vec4 col = mix(ink, accent, red); float al = v * col.a * qt_Opacity;
    fragColor = vec4(col.rgb * al, al);
}
