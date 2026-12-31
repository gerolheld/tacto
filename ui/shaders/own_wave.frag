#version 440
// Звук для своих виджетов. form 0 снизу, 1 сверху, 2 от середины, 3 кругом. skin 0 точки, 1 палочки, 2 кирпичики, 3 линия, 4 заливка.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float form;
    float skin;
    float count;
    float gap;        // 0..0.9: доля промежутка
    float bend;       // 0 прямые углы, 1 круглые
    float hole;       // 0..0.9: пустая середина у кольца
    float twin;       // басы в середине
    float peak;       // видны вершины
    float rest;       // видно погашенное
    float bold;       // толщина линии, px
    float way;        // 0: цвет меняется по высоте, 1: вдоль
    vec2 px;
    vec4 c1;
    vec4 c2;
    vec4 crown;
    vec4 off;
};
layout(binding = 1) uniform sampler2D wave;
const float PI = 3.14159265;
vec2 tx(float i) { return texture(wave, vec2((clamp(i, 0.0, 31.0) + 0.5) / 32.0, 0.5)).rg; }
vec2 at(float x) { float f = clamp(x, 0.0, 1.0) * 31.0, i = floor(f); return mix(tx(i), tx(i + 1.0), smoothstep(0.0, 1.0, f - i)); }
float box(vec2 p, vec2 b, float r) { r = min(r, min(b.x, b.y)); vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float seen(float d) { return 1.0 - smoothstep(-0.6, 0.6, d); }
// Где на звуке лежит место k (0..1)
float where(float k) { if (form > 2.5) { k = 1.0 - abs(1.0 - 2.0 * k); if (twin > 0.5) k = 1.0 - abs(1.0 - 2.0 * k); return k; } return twin > 0.5 ? abs(2.0 * k - 1.0) : k; }
vec4 over(vec4 a, vec4 b) { return b + a * (1.0 - b.a); }
vec4 pre(vec4 c, float a) { a *= c.a; return vec4(c.rgb * a, a); }
void main() {
    vec2 p = qt_TexCoord0 * px; float k, h, H, cw, t, dk, n = max(2.0, count); bool ring = form > 2.5, mid = form > 1.5 && !ring;
    float cell;
    if (ring) {
        vec2 q = p - px * 0.5; float R = min(px.x, px.y) * 0.5 - 1.0, r0 = R * hole; H = R - r0; float r = length(q), a = atan(-q.x, q.y); if (a < 0.0) a += 2.0 * PI;     // от низа по кругу
        k = a / (2.0 * PI); cell = floor(k * n + 0.5); float ac = cell / n * 2.0 * PI; vec2 dir = vec2(-sin(ac), cos(ac));
        h = skin > 2.5 ? r - r0 : dot(q, dir) - r0; t = dot(q, vec2(-dir.y, dir.x)); cw = 2.0 * PI * max(r0, R * 0.16) / n; if (cell > n - 0.5) cell = 0.0; dk = 2.0 * PI * max(r, 1.0);
    } else {
        k = p.x / px.x; cw = px.x / n; cell = min(n - 1.0, floor(k * n)); t = p.x - (cell + 0.5) * cw; dk = px.x;
        H = mid ? px.y * 0.5 : px.y; h = form < 0.5 ? px.y - p.y : mid ? abs(p.y - px.y * 0.5) : p.y;
    }
    vec4 col = vec4(0.0);
    if (skin > 2.5) {
        float e = 0.004, w = bold * 0.5, room = H - w - 1.0, v = at(where(k)).r * room, dv = (at(where(k + e)).r - at(where(k - e)).r) * room / (2.0 * e * dk);
        float d = (h - w - v) / sqrt(1.0 + dv * dv); vec4 c = mix(c1, c2, way > 0.5 ? where(k) : clamp(h / H, 0.0, 1.0));
        if (skin > 3.5 && (ring ? h > 0.0 : true)) col = pre(c, 0.42 * seen(d) * mix(0.35, 1.0, clamp(h / max(v, 1.0), 0.0, 1.0)));
        col = over(col, pre(c, seen(abs(d) - w)));
    } else {
        vec2 v = at(where(ring ? cell / n : (cell + 0.5) / n)); float w = max(0.6, cw * (1.0 - gap) * 0.5);
        if (skin > 0.5 && skin < 1.5) {
            float len = max(v.r * H, rest > 0.5 ? w * 2.0 : 0.0), lo = mid ? -len : 0.0; vec4 c = mix(c1, c2, way > 0.5 ? where(k) : clamp(h / H, 0.0, 1.0));
            if (len > 0.5) col = pre(v.r * H < w * 2.0 && rest > 0.5 ? mix(off, c, clamp(v.r * H / (w * 2.0), 0.0, 1.0)) : c, seen(box(vec2(t, h - (len + lo) * 0.5), vec2(w, (len - lo) * 0.5), w * bend)));
            float py = max(v.g * H, len) + w * 0.9; if (peak > 0.5 && v.g > 0.05 && py < H) col = over(col, pre(crown, seen(box(vec2(t, h - py), vec2(w, max(0.8, min(w * 0.4, 2.5))), w * bend))));
        } else {
            float pitch = skin < 0.5 ? cw : max(3.0, cw * 0.55), m = max(1.0, floor(H / pitch)), j = clamp(floor(h / pitch), 0.0, m - 1.0), lit = clamp(v.r * m - j + 0.05, 0.0, 1.0) * step(0.02, v.r);
            if (mid && skin < 0.5) { pitch = cw; j = floor(h / pitch + 0.5); m = max(1.0, floor(H / pitch - 0.5)); lit = clamp(v.r * m - j + 0.55, 0.0, 1.0) * step(0.02, v.r); }
            float yc = mid && skin < 0.5 ? j * pitch : (j + 0.5) * pitch, crest = peak * step(0.05, v.g) * step(abs(floor(v.g * (m - 1.0) + 0.5) - j), 0.5) * step(0.5, j);
            float base = j < 0.5 ? 0.5 : 0.0; if (h < -0.5 * pitch || j > m - 0.5) { fragColor = vec4(0.0); return; }
            lit = max(max(lit, crest), base * rest); vec4 c = mix(mix(c1, c2, way > 0.5 ? where(k) : j / max(1.0, m - 1.0)), crown, crest);
            float d; if (skin < 0.5) { float r = pitch * 0.5 * (1.0 - gap) * mix(0.45, 1.0, lit); d = box(vec2(t, h - yc), vec2(r), r * bend); } else d = box(vec2(t, h - yc), vec2(w, pitch * 0.5 * (1.0 - min(gap, 0.6) * 0.7)), w * bend * 0.6);
            col = pre(mix(rest > 0.5 ? off : vec4(c.rgb, 0.0), c, smoothstep(0.0, 0.35, lit)), seen(d));
        }
    }
    fragColor = col * qt_Opacity;
}
