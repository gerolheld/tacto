#version 440
// Капли: до шестнадцати скруглённых форм, которые стекаются. Заливка, рамка и стекло одни на всех.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float count;
    vec2 px;
    mat4 a0; mat4 a1; mat4 a2; mat4 a3;    // строка: середина x, y, половина ширины, половина высоты
    mat4 e0; mat4 e1; mat4 e2; mat4 e3;    // строка: скругление, доля второго цвета, вязкость с прежними, запас
    vec4 fill; vec4 fill2; vec4 line;
    vec4 rim; vec4 glint;
    float lw;
    float glass;
    float hot;
    vec2 cursor;
};
vec4 row(mat4 m, int i) { return vec4(m[0][i], m[1][i], m[2][i], m[3][i]); }
vec4 A(int i) { int j = i & 3; return i < 4 ? row(a0, j) : i < 8 ? row(a1, j) : i < 12 ? row(a2, j) : row(a3, j); }
vec4 E(int i) { int j = i & 3; return i < 4 ? row(e0, j) : i < 8 ? row(e1, j) : i < 12 ? row(e2, j) : row(e3, j); }
float box(vec2 p, vec4 a, float r) { vec2 d = abs(p - a.xy) - a.zw + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float melt(float a, float b, float k) { if (k < 0.01) return min(a, b); float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
vec4 over(vec4 under, vec3 c, float a) { return vec4(c * a, a) + under * (1.0 - a); }
void main() {
    vec2 p = qt_TexCoord0 * px;
    float d = 1e4, sum = 0.0, tone = 0.0; vec2 at = vec2(0.0), size = vec2(0.0);
    int n = int(count + 0.5);
    for (int i = 0; i < n; i++) {
        vec4 a = A(i), e = E(i); if (a.z < 0.5 || a.w < 0.5) continue;
        float r = min(e.x, min(a.z, a.w)), b = box(p, a, r), w = exp(-clamp(b, -20.0, 60.0) * 0.6);
        d = melt(d, b, e.z);
        sum += w; tone += w * e.y; at += w * (p - a.xy + a.zw); size += w * a.zw * 2.0;      // место внутри своей формы: блик и толщина у каждой свои
    }
    if (d > 1.0) { fragColor = vec4(0.0); return; }
    sum = max(sum, 1e-9); tone /= sum; at /= sum; size = max(size / sum, vec2(1.0));
    vec4 c = mix(vec4(fill.rgb, fill.a), vec4(fill2.rgb, fill2.a), smoothstep(0.42, 0.58, tone));
    float inside = max(-d, 0.0);
    vec4 o = c;
    float band = lw > 0.0 ? clamp(lw + 0.5 - inside, 0.0, 1.0) : 0.0;
    o = over(o, line.rgb / max(line.a, 0.001), line.a * band * (1.0 - smoothstep(0.42, 0.58, tone)));
    if (glass > 0.01) {      // то же, что в glass.frag
        vec4 g = vec4(0.0); vec3 rc = rim.rgb / max(rim.a, 0.001), gc = glint.rgb / max(glint.a, 0.001);
        float thick = clamp(min(size.x, size.y) * 0.16, 2.5, 9.0), near = hot * exp(-dot(p - cursor, p - cursor) / 8100.0);
        float side = dot(normalize(at / size - 0.5 + 0.0001), vec2(-0.55, -0.83));
        float lit = 0.16 + 0.84 * pow(max(side, 0.0), 1.5) + 0.55 * pow(max(-side, 0.0), 2.5);
        g = over(g, vec3(0.0), 0.30 * exp(-max(size.y - at.y, 0.0) / thick));
        g = over(g, rc, rim.a * 0.30 * exp(-inside / (thick * 0.55)) * (lit + near));
        float top = 1.0 - smoothstep(0.0, min(size.y * 0.52, 44.0), at.y);
        g = over(g, gc, glint.a * (0.085 * top * top + 0.11 * near));
        g = over(g, mix(rc, gc, clamp(near + pow(max(side, 0.0), 6.0) * 0.6, 0.0, 1.0)), rim.a * (1.0 - smoothstep(0.55, 1.6, inside)) * clamp(lit * 0.85 + near, 0.0, 1.0));
        g *= glass * min(1.0, c.a * 2.5);
        o = g + o * (1.0 - g.a);
    }
    fragColor = o * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
