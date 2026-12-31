// Общее для статичных фонов. Кадр рисуется один раз и стоит, поэтому сглаживание честное, по всей площади.
// Ни времени, ни звука, ни мыши здесь нет. Сцене остаётся написать shade. uv: ноль в середине, единица это высота экрана, y вниз
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // размер экрана в точках
    float square;    // 0 круглые точки, 1 квадратные
    vec4 base;       // цвета стиля
    vec4 ink;
    vec4 accent;
    vec4 solid;
    vec4 paper;
    vec4 splitA;
    vec4 splitB;
    float lamp;      // 1 светлая тема
    float rich;      // 1: у стиля есть вторая пара цветов, фон может быть разноцветным
    float aa;
    vec2 shift;      // середина стола занята: рисунок отъезжает к краю
};
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, s, -s, c); }
vec3 B, I, A, S, P, C1, C2;      // фон, чернила, акцент, заливка, карточка, вторая пара
vec3 shade(vec2 uv);
void main() {
    B = lin(base); I = lin(ink); A = lin(accent); S = lin(solid); P = lin(paper); C1 = lin(splitA); C2 = lin(splitB);
    vec2 px = qt_TexCoord0 * res; vec3 s = vec3(0.); int n = int(aa + .5);
    for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) s += pow(clamp(shade((px + (vec2(i, j) + .5) / float(n) - .5 - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    s /= float(n * n);
    s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
