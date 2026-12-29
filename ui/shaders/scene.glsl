// Общее для фонов: что приходит из Scene.qml, цвета, шум
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // размер экрана в точках
    float t;         // время сцены
    float square;    // 0 круглые точки, 1 квадратные
    vec4 base;       // цвета темы
    vec4 ink;
    vec4 accent;
    vec4 splitA;
    vec4 splitB;
    float kick;      // смена стола: толчок и затухание
    vec2 cur;        // курсор, как uv
    float near_;     // 1: курсор над столом
    float beat;      // удар музыки, гаснет
    float snap;
    float seed;
    float lamp;      // 1 светлая тема
    vec4 b0; vec4 b1; vec4 b2; vec4 b3; vec4 b4;   // своё у каждой сцены
    vec4 spot;
    float aa;
    vec2 shift;      // середина стола занята: сцена отъезжает к краю
    float pump;      // тот же удар с разгоном
    float heat;      // насколько музыка громкая
    vec4 m0;         // музыка, сглаженная пружинами: низ, середина, верх и ход волны
};
layout(binding = 1) uniform sampler2D wave;   // полосы звука
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }
float band(float x) { x = clamp(x, 0., 1.) * 31.; float i = floor(x), k = x - i; return mix(texture(wave, vec2((i + .5) / 32., .5)).r, texture(wave, vec2((min(i + 1., 31.) + .5) / 32., .5)).r, k); }
float edge = 9.;      // сколько точек экрана до ближайшего края: сцена пишет сюда, сглаживаем только края
vec3 shade(vec2 uv);
void main() {
    vec2 px = qt_TexCoord0 * res; vec3 s = pow(clamp(shade((px - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2)); int n = int(aa + .5);
    if (n > 1 && edge < 1.) { s = vec3(0.);
    for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) s += pow(clamp(shade((px + (vec2(i, j) + .5) / float(n) - .5 - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    s /= float(n * n); }
    s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
