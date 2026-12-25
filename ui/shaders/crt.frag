#version 440
// Поверхность битого экрана. Рисунок неподвижный и лежит под текстом. Картинка шире самой поверхности на grow: часть её вылезает наружу.
// Форма разрезана: несколько полос уехали вбок и взяли с собой край. phase растёт на единицу: у трети поверхностей одни полосы
// плавно встают на место, а другие отъезжают.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lines;      // строки
    float grain;      // зерно
    float split;      // расслоение цвета
    float way;        // 1 тёмная тема, -1 светлая
    float grow;
    float loose;      // насколько разъехались полосы: 1 в покое, меньше под курсором
    float phase;
    float seed;       // у каждой поверхности свои места разрезов
    vec2 px;          // размер поверхности без запаса
    vec2 lean;        // куда расходится цвет: в покое вбок, под курсором к нему
    vec4 radii;       // верх-лево, верх-право, низ-право, низ-лево
    vec4 splitA;
    vec4 splitB;
    vec4 ink;
    vec4 fill;        // цвет самой поверхности
    vec4 back;        // что под ней
};
float box(vec2 q) {
    vec2 p = q - px * 0.5, h = px * 0.5;
    float r = p.x < 0.0 ? (p.y < 0.0 ? radii.x : radii.w) : (p.y < 0.0 ? radii.y : radii.z);
    vec2 d = abs(p) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec4 over(vec4 under, vec3 c, float a) { a = clamp(a, 0.0, 1.0); return vec4(c * a, a) + under * (1.0 - a); }
vec3 raw(vec4 c) { return c.rgb / max(c.a, 0.001); }
float cover(float d) { return clamp(0.5 - d, 0.0, 1.0); }
// Сдвиг полосы в этой строке. set: какой набор разрезов
float slip(float y, float own, float set) {
    float s = 0.0;
    for (int i = 0; i < 4; i++) {
        float n = float(i) * 7.0 + set * 31.0, at = (0.10 + 0.8 * hash(vec2(own, n + 1.0))) * px.y, tall = 2.0 + 13.0 * pow(hash(vec2(own, n + 2.0)), 2.0);
        if (y > at && y < at + tall) s = (hash(vec2(own, n + 3.0)) - 0.5) * 2.0;
    }
    return s;
}
void main() {
    vec2 p = qt_TexCoord0 * (px + 2.0 * grow) - grow, cell = floor(p);
    float small = min(px.x, px.y), big = smoothstep(34.0, 110.0, small), own = seed, inside = cover(box(p));
    vec3 a = raw(splitA), b = raw(splitB), body = raw(fill), under = raw(back);
    vec4 o = vec4(0.0);
    vec2 off = lean * mix(1.1, 2.2, big) * split, q = p;      // q: точка с учётом сдвига полосы
    if (grow > 0.5) {
        float at = floor(phase) + floor(hash(vec2(own, 5.0)) * 3.0), set = floor(at / 3.0), s = slip(p.y, own, set);
        if (phase > floor(phase) && at - set * 3.0 > 1.5) s = mix(s, slip(p.y, own, set + 1.0), phase - floor(phase));
        s *= 11.0 * big * min(split, 1.3) * loose;
        if (abs(s) > 0.6) {
            float m = cover(box(p - vec2(s, 0.0)));
            o = over(o, under, inside * (1.0 - m));                        // откуда полоса ушла
            o = over(o, body, m * (1.0 - inside));                          // куда приехала
            inside = m; q = p - vec2(s, 0.0); off *= 1.8;
        }
    }
    vec4 face = vec4(0.0);
    vec2 c = p / px * 2.0 - 1.0;
    float bulge = dot(c, c);        // углы чуть темнее середины
    face = over(face, raw(ink), max(0.0, 1.0 - bulge * 0.75) * 0.016 * big * (way > 0.0 ? 1.0 : 0.0));
    face = over(face, vec3(0.0), smoothstep(0.55, 2.0, bulge) * (way > 0.0 ? 0.14 : 0.03) * big);
    face = over(face, vec3(0.0), (mod(cell.y, 3.0) < 1.0 ? 1.0 : 0.0) * lines * mix(way > 0.0 ? 0.32 : 0.05, 0.05, smoothstep(0.35, 0.7, dot(body, vec3(0.3, 0.6, 0.1)))));      // на светлой заливке строки тише, иначе рябят под текстом
    float n = hash(cell + own) - 0.5;
    face = over(face, n > 0.0 ? raw(ink) : vec3(0.0), abs(n) * grain * (way > 0.0 ? 0.075 : 0.05));
    // серпы: цвет там, где своя форма есть, а сдвинутой уже нет
    float da = box(q + off), db = box(q - off), loud = mix(0.55, 0.95, big) * min(split, 1.0);
    vec2 dir = normalize(c + 0.0001);
    face = over(face, a, splitA.a * (cover(-da - 0.2) * loud + exp(min(da, 0.0) / 0.8) * clamp(dot(dir, lean), 0.0, 1.0) * 0.1 * big));
    face = over(face, b, splitB.a * (cover(-db - 0.2) * loud + exp(min(db, 0.0) / 0.8) * clamp(dot(dir, -lean), 0.0, 1.0) * 0.1 * big));
    o = face * inside + o * (1.0 - face.a * inside);
    fragColor = o * qt_Opacity;
}
