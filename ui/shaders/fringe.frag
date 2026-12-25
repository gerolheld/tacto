#version 440
// Рисунок в «Глитче»: под ним два цветных следа, пара рядов сдвинута. phase растёт на единицу: одни ряды плавно встают на место, другие отъезжают.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float gap;        // расхождение цвета
    float row;        // высота ряда, 0: ряды не сдвигать
    float edge;       // запас вокруг рисунка
    float phase;
    float way;        // 1 тёмная тема, -1 светлая
    vec2 px;
    vec4 splitA;
    vec4 splitB;
};
layout(binding = 1) uniform sampler2D source;
float off(float r, float set) { float n = fract(sin(r * 12.9898 + set * 4.137 + 4.1) * 43758.5453); return n > 0.78 ? (n - 0.89) * 13.0 : 0.0; }
// След дают только горящие точки, погасшие почти сливаются с фоном
float lit(vec4 c) { float l = dot(c.rgb, vec3(0.3, 0.6, 0.1)) / max(c.a, 0.001); return c.a * (way > 0.0 ? smoothstep(0.16, 0.36, l) : 1.0 - smoothstep(0.62, 0.80, l)); }
void main() {
    vec2 p = qt_TexCoord0 * px;
    float s = 0.0;
    if (row > 0.5) { float r = floor((p.y - edge) / row), k = floor(phase), f = phase - k; s = off(r, k); if (f > 0.0) s = mix(s, off(r, k + 1.0), f); }
    float wide = gap * (1.0 + min(1.0, abs(s)) * 0.9);
    p.x += s * gap;
    vec4 c = texture(source, p / px);
    float a = lit(texture(source, (p + vec2(wide, 0.0)) / px)), b = lit(texture(source, (p - vec2(wide, 0.0)) / px));
    vec4 t = vec4(splitA.rgb / max(splitA.a, 0.001), 1.0) * a * splitA.a * 0.9;
    t = vec4(splitB.rgb / max(splitB.a, 0.001), 1.0) * b * splitB.a * 0.9 * (1.0 - t.a * 0.5) + t * (1.0 - b * splitB.a * 0.45);
    fragColor = (c + t * (1.0 - c.a)) * qt_Opacity;
}
