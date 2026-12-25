#version 440
// Сбой картинки: несколько полосок сдвинуты, по их краям расходится цвет. Яркость в целом не меняется, вспышек нет.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float seed;
    float force;      // 0..1,5
    float way;        // 1 тёмная тема, -1 светлая
    vec2 px;
    vec4 calm0;       // места, которые нельзя искажать: левый верхний и правый нижний угол
    vec4 calm1;
    vec4 calm2;
    vec4 calm3;
    vec4 splitA;
    vec4 splitB;
};
layout(binding = 1) uniform sampler2D source;
float rnd(float n) { return fract(sin(n * 91.3458 + seed * 3.17) * 47453.5453); }
bool within(vec2 p, vec4 r) { return p.x > r.x && p.y > r.y && p.x < r.z && p.y < r.w; }
float lum(vec4 c) { return dot(c.rgb, vec3(0.299, 0.587, 0.114)); }
vec4 at(vec2 p) { return p.x < 0.0 || p.x > px.x ? vec4(0.0) : texture(source, p / px); }
void main() {
    vec2 p = qt_TexCoord0 * px;
    vec4 plain = texture(source, qt_TexCoord0);
    if (within(p, calm0) || within(p, calm1) || within(p, calm2) || within(p, calm3)) { fragColor = plain * qt_Opacity; return; }
    // полоски разной высоты: широкие и внутри них тонкие
    float tall = clamp(px.y * 0.09, 5.0, 34.0), row = floor((p.y + rnd(3.0) * tall) / tall), thin = floor(p.y / 3.0);
    float hurt = step(1.0 - 0.26 * min(force, 1.4), rnd(row + 11.0)), fine = step(1.0 - 0.02 * force, rnd(thin + 57.0));
    float reach = clamp(px.x * 0.05, 3.0, 20.0) * force;
    float shift = (rnd(row + 29.0) - 0.5) * 2.0 * reach * hurt + (rnd(thin + 83.0) - 0.5) * 1.2 * reach * fine;
    float gap = (0.45 + 2.6 * hurt) * min(force, 1.4);
    vec2 q = vec2(p.x - shift, p.y);
    vec4 c = at(q), a = at(q + vec2(gap, 0.0)), b = at(q - vec2(gap, 0.0));
    // цветной след ложится только на фон рядом с буквой, сама буква остаётся своего цвета
    float ka = clamp((lum(a) - lum(c)) * way, 0.0, 1.0) * 0.85, kb = clamp((lum(b) - lum(c)) * way, 0.0, 1.0) * 0.85;
    c.rgb = mix(c.rgb, splitA.rgb / max(splitA.a, 0.001) * c.a, ka);
    c.rgb = mix(c.rgb, splitB.rgb / max(splitB.a, 0.001) * c.a, kb);
    // у края формы след выходит наружу
    float ea = max(a.a - c.a, 0.0) * 0.55, eb = max(b.a - c.a, 0.0) * 0.55;
    c += vec4(splitA.rgb / max(splitA.a, 0.001), 1.0) * ea * (1.0 - c.a);
    c += vec4(splitB.rgb / max(splitB.a, 0.001), 1.0) * eb * (1.0 - c.a);
    fragColor = c * qt_Opacity;
}
