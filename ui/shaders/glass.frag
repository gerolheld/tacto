#version 440
// Стекло поверх подложки: кромка, свет в толще края, блик сверху и свет под курсором. Сама подложка и размытие не здесь.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float hot;        // 0..1: курсор на стекле
    vec2 px;
    vec2 cursor;
    vec4 radii;       // верх-лево, верх-право, низ-право, низ-лево
    vec4 rim;
    vec4 glint;
};
float box(vec2 p, vec2 h) {
    float r = p.x < 0.0 ? (p.y < 0.0 ? radii.x : radii.w) : (p.y < 0.0 ? radii.y : radii.z);
    vec2 d = abs(p) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
vec4 over(vec4 under, vec3 c, float a) { return vec4(c * a, a) + under * (1.0 - a); }
void main() {
    vec2 p = qt_TexCoord0 * px;
    float d = box(p - px * 0.5, px * 0.5), inside = max(-d, 0.0);
    vec3 rc = rim.rgb / max(rim.a, 0.001), gc = glint.rgb / max(glint.a, 0.001);
    float small = min(px.x, px.y);
    float thick = clamp(small * 0.16, 2.5, 9.0);      // толщина стекла по краю
    float near = hot * exp(-dot(p - cursor, p - cursor) / 8100.0);
    // свет падает сверху слева, снизу справа возвращается слабее
    float side = dot(normalize(qt_TexCoord0 - 0.5 + 0.0001), vec2(-0.55, -0.83));
    float lit = 0.16 + 0.84 * pow(max(side, 0.0), 1.5) + 0.55 * pow(max(-side, 0.0), 2.5);
    vec4 o = vec4(0.0);
    // тень в толще у нижней кромки
    o = over(o, vec3(0.0), 0.30 * exp(-(px.y - p.y) / thick) * step(d, 0.0));
    // свечение в толще края
    o = over(o, rc, rim.a * 0.30 * exp(-inside / (thick * 0.55)) * (lit + near));
    // блик сверху и свет под курсором
    float top = 1.0 - smoothstep(0.0, min(px.y * 0.52, 44.0), p.y);
    o = over(o, gc, glint.a * (0.085 * top * top + 0.11 * near));
    // сама кромка
    float edge = 1.0 - smoothstep(0.55, 1.6, inside);
    o = over(o, mix(rc, gc, clamp(near + pow(max(side, 0.0), 6.0) * 0.6, 0.0, 1.0)), rim.a * edge * clamp(lit * 0.85 + near, 0.0, 1.0));
    fragColor = o * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
