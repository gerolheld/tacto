// Фон целиком: полосы звука и сглаживание краёв. Сцене остаётся написать shade
#include "scene_buf.glsl"
layout(binding = 1) uniform sampler2D wave;   // полосы звука
float band(float x) { x = clamp(x, 0., 1.) * 31.; float i = floor(x), k = x - i; return mix(texture(wave, vec2((i + .5) / 32., .5)).r, texture(wave, vec2((min(i + 1., 31.) + .5) / 32., .5)).r, k); }
float dim = 1.;       // насколько место освещено: в темноте на край хватает одного отсчёта
float edge = 9.;      // сколько точек экрана до ближайшего края: сцена пишет сюда, сглаживаем только края
vec3 shade(vec2 uv);
void main() {
    vec2 px = qt_TexCoord0 * res; vec3 s = pow(clamp(shade((px - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    // Край: к середине добавляем ещё три отсчёта вокруг неё, сама середина уже посчитана
    if (aa > 1.5 && edge < .75) {
        int n = dim < .12 ? 1 : 3;
        for (int i = 0; i < n; i++) { vec2 o = i == 0 ? vec2(-.375, -.125) : i == 1 ? vec2(.125, -.375) : vec2(.25, .375); if (n == 1) o = vec2(.3, .3); s += pow(clamp(shade((px + o - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2)); }
        s /= float(n + 1);
    }
    s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
