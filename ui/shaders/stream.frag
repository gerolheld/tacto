#version 440
// Поток сети: приём падает, отдача поднимается. Чем быстрее качает, тем гуще и быстрее точки.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pitch;
    float square;
    float big;
    float down;       // 0..1 густота
    float up;
    float runDown;    // пройдено клеток, по кругу 512
    float runUp;
    float push;
    vec2 px;
    vec2 cursor;
    vec4 ink;
    vec4 accent;
    vec4 off;
};
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main() {
    vec2 n = floor(px / pitch), o = (px - n * pitch) * 0.5, p = qt_TexCoord0 * px - o; float cx = floor(p.x / pitch);
    if (cx < 0.0 || cx >= n.x || p.y < 0.0 || p.y >= n.y * pitch) { fragColor = vec4(0.0); return; }
    bool rise = mod(cx, 4.0) > 2.5;                                   // каждый четвёртый столбик отдаёт
    // Струи огибают курсор
    float x0 = (cx + 0.5) * pitch, dx = x0 - (cursor.x - o.x), dy = p.y - (cursor.y - o.y), near = push * exp(-(dx * dx + dy * dy) / 1600.0); x0 += sign(dx + 0.01) * near * pitch * 0.45;
    float sp = 1.0 + 0.25 * floor(hash(vec2(cx, 7.0)) * 4.0), y = p.y / pitch, way = rise ? -1.0 : 1.0, run = (rise ? runUp : runDown) * sp * way;
    float cell = floor(y - run), at = (cell + run + 0.5) * pitch, id = mod(cell, 128.0), thick = rise ? up : down;
    // Капля с хвостом: голова яркая, за ней две точки слабее
    float v = 0.0; for (int i = 0; i < 4; i++) { float h = hash(vec2(cx, mod(id + way * float(i), 128.0))); if (h < thick * 0.34) v = max(v, 1.0 - float(i) * 0.27); }
    v *= smoothstep(0.0, 1.5, y) * smoothstep(0.0, 1.5, n.y - y);
    vec2 q = p - vec2(x0, at); float r = pitch * 0.5 * mix(0.2, big, v), d = mix(length(q), max(abs(q.x), abs(q.y)), square), live = v > 0.01 ? (1.0 - smoothstep(r - 0.6, r + 0.6, d)) * v : 0.0;
    vec2 g = p - (floor(p / pitch) + 0.5) * pitch; float r0 = pitch * 0.13, still = (1.0 - smoothstep(r0 - 0.6, r0 + 0.6, mix(length(g), max(abs(g.x), abs(g.y)), square)));
    vec4 a = off * vec4(vec3(1.0), 1.0); float ga = still * off.a * (1.0 - live); vec4 c = rise ? accent : ink; float la = live * c.a;
    fragColor = vec4(a.rgb * ga + c.rgb * la, ga + la) * qt_Opacity;
}
