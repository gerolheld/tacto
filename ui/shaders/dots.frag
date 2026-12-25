#version 440
// Точечный экран. Каждая ячейка плавно переходит от прошлого кадра к новому со своей задержкой.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;   // 0..1 переход между кадрами
    float dotSize;    // доля ячейки, занятая горящей точкой
    float offSize;    // то же для погасшей
    float roundness;  // 1 круг, 0 квадрат
    float stagger;    // разброс задержек
    float circle;     // 1: круглый экран
    vec2 grid;
    vec2 px;          // размер в пикселях
    vec2 cursor;      // в клетках
    float push;       // точки расступаются от курсора, доля клетки
    float reach;      // докуда, в клетках
    vec4 onColor;
    vec4 offColor;
    vec4 accentColor;
    float ghost;      // «Глитч»: на сколько клеток расходится цвет, 0 в других стилях
    vec4 splitA;
    vec4 splitB;
};
layout(binding = 1) uniform sampler2D prevTex;
layout(binding = 2) uniform sampler2D nextTex;

vec2 look(vec2 uv, out float change, out float p) {
    vec4 a = texture(prevTex, uv), b = texture(nextTex, uv);
    p = clamp(progress * (1.0 + stagger) - stagger * b.b, 0.0, 1.0);   // очередь точки записана в синем канале
    p = p * p * (3.0 - 2.0 * p); change = abs(a.r - b.r);
    return mix(a.rg, b.rg, p);
}
float look1(vec2 cell) { if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= grid.x || cell.y >= grid.y) return 0.0; float ch, p; return look((cell + 0.5) / grid, ch, p).r; }
vec4 one(vec2 g, vec2 cell) {
    vec2 uv = (cell + 0.5) / grid;
    if (cell.x < 0.0 || cell.y < 0.0 || cell.x >= grid.x || cell.y >= grid.y) return vec4(0.0);
    if (circle > 0.5) { vec2 d = (cell + 0.5 - grid * 0.5) / (grid * 0.5); if (dot(d, d) > 1.0) return vec4(0.0); }
    float change, p; vec2 v = look(uv, change, p), at = cell + 0.5;
    if (push > 0.001) { vec2 d = at - cursor; float l = length(d); at += d / max(l, 0.05) * push * exp(-l * l / (reach * reach)) * (0.35 + 0.65 * v.r); }
    float bump = change * sin(3.14159265 * p) * 0.22;
    float half_ = 0.5 * clamp(mix(offSize, dotSize, v.r) + bump, 0.0, 1.0), r = half_ * roundness;
    vec2 e = abs(g - at) - vec2(half_ - r);
    float dist = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - r;
    float aa = max(grid.x / max(px.x, 1.0), grid.y / max(px.y, 1.0)) * 0.75;
    vec4 c = mix(offColor, mix(onColor, accentColor, clamp(v.g, 0.0, 1.0)), clamp(v.r, 0.0, 1.0));
    float al = c.a * (1.0 - smoothstep(-aa, aa, dist));
    return vec4(c.rgb * al, al);
}
float slip(float row) { float n = fract(sin(row * 12.9898 + grid.x * 3.7) * 43758.5453); return n > 0.80 ? (n - 0.9) * 9.0 : 0.0; }
void main() {
    vec2 g = qt_TexCoord0 * grid;
    if (ghost > 0.001) g.x += slip(floor(g.y)) * ghost;
    vec2 cell = floor(g);
    vec4 c = one(g, cell);
    if (push > 0.001) for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { if (i == 0 && j == 0) continue; vec4 o = one(g, cell + vec2(i, j)); c = o + c * (1.0 - o.a); }
    if (ghost > 0.001) {
        vec2 ga = g + vec2(ghost, 0.0), gb = g - vec2(ghost, 0.0);
        // след только от горящих точек
        float la = one(ga, floor(ga)).a * look1(floor(ga)), lb = one(gb, floor(gb)).a * look1(floor(gb));
        vec4 t = vec4(splitA.rgb / max(splitA.a, 0.001), 1.0) * la * 0.85 * splitA.a;
        vec4 u = vec4(splitB.rgb / max(splitB.a, 0.001), 1.0) * lb * 0.85 * splitB.a;
        t = t + u * (1.0 - t.a * 0.5); t.a = min(t.a, 1.0); t.rgb = min(t.rgb, vec3(t.a));
        c = c + t * (1.0 - c.a * smoothstep(0.0, 0.5, look1(cell)));
    }
    fragColor = c * qt_Opacity;
}
