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
};
layout(binding = 1) uniform sampler2D prevTex;
layout(binding = 2) uniform sampler2D nextTex;

vec2 look(vec2 uv, out float change, out float p) {
    vec4 a = texture(prevTex, uv), b = texture(nextTex, uv);
    p = clamp(progress * (1.0 + stagger) - stagger * b.b, 0.0, 1.0);   // очередь точки записана в синем канале
    p = p * p * (3.0 - 2.0 * p); change = abs(a.r - b.r);
    return mix(a.rg, b.rg, p);
}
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
void main() {
    vec2 g = qt_TexCoord0 * grid;
    vec2 cell = floor(g);
    vec4 c = one(g, cell);
    if (push > 0.001) for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { if (i == 0 && j == 0) continue; vec4 o = one(g, cell + vec2(i, j)); c = o + c * (1.0 - o.a); }
    fragColor = c * qt_Opacity;
}
