#version 440
// Капли: до шестнадцати скруглённых форм, которые стекаются. Заливка и рамка одни на всех.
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
    float lw;
};
vec4 row(mat4 m, int i) { return vec4(m[0][i], m[1][i], m[2][i], m[3][i]); }
vec4 A(int i) { int j = i & 3; return i < 4 ? row(a0, j) : i < 8 ? row(a1, j) : i < 12 ? row(a2, j) : row(a3, j); }
vec4 E(int i) { int j = i & 3; return i < 4 ? row(e0, j) : i < 8 ? row(e1, j) : i < 12 ? row(e2, j) : row(e3, j); }
float box(vec2 p, vec4 a, float r) { vec2 d = abs(p - a.xy) - a.zw + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float melt(float a, float b, float k) { if (k < 0.01) return min(a, b); float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
vec4 over(vec4 under, vec3 c, float a) { return vec4(c * a, a) + under * (1.0 - a); }
void main() {
    vec2 p = qt_TexCoord0 * px;
    float d = 1e4, sum = 0.0, tone = 0.0;
    int n = int(count + 0.5);
    for (int i = 0; i < n; i++) {
        vec4 a = A(i), e = E(i); if (a.z < 0.5 || a.w < 0.5) continue;
        float r = min(e.x, min(a.z, a.w)), b = box(p, a, r), w = exp(-clamp(b, -20.0, 60.0) * 0.6);
        d = melt(d, b, e.z);
        sum += w; tone += w * e.y;
    }
    if (d > 1.0) { fragColor = vec4(0.0); return; }
    sum = max(sum, 1e-9); tone /= sum;
    vec4 c = mix(vec4(fill.rgb, fill.a), vec4(fill2.rgb, fill2.a), smoothstep(0.42, 0.58, tone));
    float inside = max(-d, 0.0);
    vec4 o = c;
    float band = lw > 0.0 ? clamp(lw + 0.5 - inside, 0.0, 1.0) : 0.0;
    o = over(o, line.rgb / max(line.a, 0.001), line.a * band * (1.0 - smoothstep(0.42, 0.58, tone)));
    fragColor = o * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
