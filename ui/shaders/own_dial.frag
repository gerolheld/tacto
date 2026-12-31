#version 440
// Одно число шкалой для своих виджетов. form 0 дуга, 1 вправо, 2 вверх. skin 0 сплошная, 1 точки, 2 деления.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float form;
    float skin;
    float v;
    float sweep;      // градусы
    float thick;      // px
    float count;
    float gap;
    float bend;
    float rest;
    vec2 px;
    vec4 c1;
    vec4 c2;
    vec4 off;
};
const float PI = 3.14159265;
float box(vec2 p, vec2 b, float r) { r = min(r, min(b.x, b.y)); vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float seen(float d) { return 1.0 - smoothstep(-0.6, 0.6, d); }
vec4 pre(vec4 c, float a) { a *= c.a; return vec4(c.rgb * a, a); }
vec4 over(vec4 a, vec4 b) { return b + a * (1.0 - b.a); }
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * px; float x = clamp(v, 0.0, 1.0), n = max(2.0, count), w = thick * 0.5; vec4 col = vec4(0.0);
    if (form < 0.5) {
        float R = min(px.x, px.y) * 0.5 - w - 1.0, half_ = radians(min(sweep, 360.0)) * 0.5, r = length(p), a; bool whole = sweep > 359.0;
        if (whole) p = -p; a = atan(p.x, -p.y);      // полный круг начинается сверху, как часы
        float k = clamp((a + half_) / (2.0 * half_), 0.0, 1.0);
        if (skin < 0.5) {
            float e = -half_ + 2.0 * half_ * x; vec2 s = vec2(sin(-half_), -cos(half_)) * R, f = vec2(sin(e), -cos(e)) * R, g = vec2(sin(half_), -cos(half_)) * R;
            float ends = bend > 0.5 ? 0.0 : 1e4, body = abs(r - R) - w, tr = whole || abs(a) <= half_ ? body : min(length(p - s), length(p - g)) - w + ends, li = a >= -half_ && a <= e ? body : min(length(p - s), length(p - f)) - w + ends;
            if (rest > 0.5) col = pre(off, seen(tr)); if (x > 0.002) col = over(col, pre(mix(c1, c2, a > e ? x : k), seen(li)));
        } else {
            float m = whole ? n : n - 1.0, i = floor(k * m + 0.5); if (whole && i > n - 0.5) i = 0.0; float ai = -half_ + 2.0 * half_ * i / m; vec2 d = vec2(sin(ai), -cos(ai)); vec2 q = vec2(dot(p, vec2(-d.y, d.x)), dot(p, d) - R);
            float cw = 2.0 * half_ * R / m * (1.0 - gap) * 0.5, lit = clamp(x * n - i, 0.0, 1.0), s = skin < 1.5 ? min(cw, w) * mix(0.55, 1.0, lit) : cw;
            col = pre(mix(rest > 0.5 ? off : vec4(c1.rgb, 0.0), mix(c1, c2, i / m), lit), seen(skin < 1.5 ? box(q, vec2(s), s * bend) : box(q, vec2(s, w), min(s, w) * bend)));
        }
    } else {
        bool up = form > 1.5; vec2 s = up ? px.yx : px, q = up ? vec2(-p.y, p.x) : p; float L = s.x; w = min(w, s.y * 0.5 - 0.5); float k = clamp(q.x / L + 0.5, 0.0, 1.0);
        if (skin < 0.5) {
            float len = max(L * x, w * 2.0); if (rest > 0.5) col = pre(off, seen(box(q, vec2(L * 0.5 - 0.5, w), w * bend)));
            if (x > 0.002) col = over(col, pre(mix(c1, c2, k), seen(box(vec2(q.x + L * 0.5 - len * 0.5, q.y), vec2(len * 0.5 - 0.5, w), w * bend))));
        } else {
            float step_ = L / n, i = clamp(floor((q.x + L * 0.5) / step_), 0.0, n - 1.0), cw = step_ * (1.0 - gap) * 0.5, lit = clamp(x * n - i, 0.0, 1.0); vec2 c = vec2(q.x + L * 0.5 - (i + 0.5) * step_, q.y); float r = min(cw, w) * mix(0.55, 1.0, lit);
            col = pre(mix(rest > 0.5 ? off : vec4(c1.rgb, 0.0), mix(c1, c2, i / (n - 1.0)), lit), seen(skin < 1.5 ? box(c, vec2(r), r * bend) : box(c, vec2(cw, w), min(cw, w) * bend)));
        }
    }
    fragColor = col * qt_Opacity;
}
