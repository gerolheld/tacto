#version 440
// Куда уехал каждый ломоть. Это одно на весь кадр, поэтому считаем по углам, а не в каждой точке экрана
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(location = 1) out vec4 s0;
layout(location = 2) out vec4 s1;
layout(location = 3) out vec4 s2;
layout(location = 4) out vec4 s3;
layout(location = 5) out vec4 s4;
layout(location = 6) out vec4 s5;
layout(location = 7) out vec4 s6;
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
    float snap;      // сбой, 0..1
    float seed;
    float lamp;      // 1 светлая тема
    vec4 b0; vec4 b1; vec4 b2; vec4 b3; vec4 b4;   // шары: место и радиус
    vec4 spot;       // пятнышко на красном шаре
    float aa;
    vec2 shift;      // середина стола занята: сцена отъезжает к краю
    float pump;      // тот же удар с разгоном
};
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
const float HH = .205, HF = .0905, RR = 1.12;
vec2 slot(int i) {   // куда уехал ломоть
    float k = float(i), a = h1(k * 2.7 + 4.), b = h1(k * 5.3 + 1.), v = t * (.10 + .09 * h1(k + 9.));
    float x = (a - .5) * 1.05 * step(.42, b) * (.62 + .38 * sin(v + k * 1.9)) + .035 * sin(v * 1.7 + k); float z = (b - .5) * .25;
    float y = k * HH, heal = near_ * exp(-pow((-y / 3.09 + .013 - cur.y) * 7., 2.)); x *= 1. - heal; z *= 1. - heal;
    x += kick * (.18 + .5 * h1(k + 31.)) * (h1(k + 5.) > .5 ? 1. : -.6) + pump * .10 * (h1(k * 3.1) - .5);
    x += snap * (h1(k * 7.7 + seed) - .5) * 1.5 * step(.45, h1(k * 3.3 + seed * 1.7)); return vec2(x, z);
}
void main() {
    qt_TexCoord0 = qt_MultiTexCoord0; gl_Position = qt_Matrix * qt_Vertex;
    s0 = vec4(slot(-6), slot(-5)); s1 = vec4(slot(-4), slot(-3)); s2 = vec4(slot(-2), slot(-1)); s3 = vec4(slot(0), slot(1)); s4 = vec4(slot(2), slot(3)); s5 = vec4(slot(4), slot(5)); s6 = vec4(slot(6), slot(7));
}
