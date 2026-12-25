#version 440
// Жидкость у края экрана и струна. Всё в координатах «вдоль края, вглубь экрана».
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float wire; float level; float neck; vec2 size; float flip; float vert;
    float lw; float n; float gain; float room; float pull; float pullAt; float pluck; float pluckAt;
    vec4 fill; vec4 line; vec4 lineB; vec4 lit; vec4 litBox;
    mat4 d0; mat4 d1; mat4 d2; mat4 d3; mat4 d4;
};
layout(binding = 1) uniform sampler2D wave;
float cap(vec2 p, vec2 h) { float r = min(h.x, h.y); vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
vec4 drop(int i) { int j = i / 4; mat4 m = j == 0 ? d0 : j == 1 ? d1 : j == 2 ? d2 : j == 3 ? d3 : d4; int c = i - j * 4; return vec4(m[0][c], m[1][c], m[2][c], m[3][c]); }
void main() {
    vec2 p = qt_TexCoord0 * size, q = vert > 0.5 ? p.yx : p; float lim = vert > 0.5 ? size.x : size.y; if (flip > 0.5) q.y = lim - q.y;
    float s, solid = 1e4, node = 1e4; int num = int(n);
    if (wire > 0.5) {
        for (int i = 0; i < num; i++) { vec4 v = drop(i); if (v.z > 0.4) node = min(node, abs(q.x - v.x) - v.z); }
        // Между узлами струна колеблется, в самих узлах стоит
        float free_ = smoothstep(0.0, 16.0, node), u = abs(q.x / room * 2.0 - 1.0), w = texture(wave, vec2(0.02 + u * 0.96, 0.5)).r;
        float g = (q.x - pullAt) / 64.0, h = (q.x - pluckAt) / 190.0;
        float y = level + pull * exp(-g * g) + free_ * (gain * w * sin(q.x * 0.26) + pluck * exp(-h * h) * cos((q.x - pluckAt) * 0.085));
        float dy = vert > 0.5 ? dFdy(y) : dFdx(y); s = abs(q.y - y) / sqrt(1.0 + dy * dy) - lw * 0.5;      // на крутом изгибе линия не тоньше
    } else s = q.y - level;
    for (int i = 0; i < num; i++) { vec4 v = drop(i); if (abs(v.z) < 0.4) continue; float c = cap(q - v.xy, vec2(abs(v.z), abs(v.w))); if (v.w < 0.0) solid = min(solid, c); s = smin(s, c, neck); }
    float l = cap(q - litBox.xy, litBox.zw); s = smin(s, l, neck);
    float a = clamp(0.5 - s, 0.0, 1.0); if (a <= 0.0) { fragColor = vec4(0.0); return; }
    float edge = smoothstep(-lw - 0.6, -lw + 0.4, s);
    // В «Глитче» левая и правая кромки разного цвета, в остальных стилях одинаковые
    vec2 n0 = vec2(dFdx(s), dFdy(s)); vec4 rim = mix(line, lineB, smoothstep(-0.5, 0.5, n0.x));
    vec4 c;
    if (wire > 0.5) c = mix(fill, rim, max(edge, clamp(4.0 - solid, 0.0, 1.0)));
    else { // блик по краю капли, как на ртути
        vec2 g = n0; float t = clamp(-s / 9.0, 0.0, 1.0), shine = pow(max(0.0, dot(normalize(g + 1e-4), normalize(vec2(-0.6, -0.8)))), 3.0) * (1.0 - t) * smoothstep(0.0, 0.18, t);
        c = mix(fill, rim, edge); c.rgb += shine * 0.34 * c.a;
    }
    c = mix(c, lit, smoothstep(1.2, -1.2, l));
    fragColor = c * a * qt_Opacity;
}
