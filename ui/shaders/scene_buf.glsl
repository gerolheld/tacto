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
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }
