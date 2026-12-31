#version 440
// Складки: мягкие слои, как бумага или глина, лежат друг на друге и бросают тень
#extension GL_GOOGLE_include_directive : enable
#include "still.glsl"
float line_(int i, float x) { float k = float(i); return (.245 - k * .098) * -1. + .062 * sin(x * (1.9 + .23 * k) + k * 1.9 + .5) + .024 * sin(x * (4.1 - .3 * k) + k * 4.1); }
vec3 tone(int i) {
    float k = float(i) / 6.;
    if (rich > .5) { vec3 c = i == 0 ? mix(B, C2, .45) : i == 1 ? mix(C2, P, .30) : i == 2 ? P : i == 3 ? C1 : i == 4 ? S : i == 5 ? mix(S, A, .55) : A; return mix(c, B, lamp > .5 ? .10 : .22); }
    return lamp > .5 ? mix(B * 1.02, vec3(.98), pow(k, .8)) : mix(B, I, .006 + .060 * pow(k, 1.5));
}
vec3 shade(vec2 uv) {
    vec2 q = rot(.50) * (uv - vec2(.30, .16)); vec3 col = B; col = mix(col, mix(I, C2, rich), .007 * (1. - lamp) * exp(-dot(uv - vec2(.5, .3), uv - vec2(.5, .3)) * 2.));
    for (int i = 0; i < 7; i++) {
        float e = .004, y = line_(i, q.x), sl = (line_(i, q.x + e) - y) / e, d = (q.y - y) / sqrt(1. + sl * sl);
        // Тень на том, что ниже: у самого края плотная, дальше рассеянная
        if (d < 0.) { float s = .50 * exp(d / .012) + .42 * exp(d / .060); col *= 1. - s * mix(.92, rich > .5 ? .34 : .30, lamp); continue; }
        vec3 t = tone(i); float lit = clamp(.5 - sl * .75, 0., 1.);      // свет сверху слева: склоны к нему светлее
        t *= mix(1., mix(.62, 1.55, lit), mix(1., rich > .5 ? .22 : .10, lamp) * (rich > .5 ? .45 : 1.));
        t = mix(t, t * mix(.55, .93, max(lamp, rich * .75)), smoothstep(.02, .20, d));      // вглубь складки темнее
        t += (rich > .5 ? .10 : mix(.085, .05, lamp)) * mix(I, vec3(1.), max(lamp, rich)) * exp(-d / .0045) * (.35 + .65 * lit);       // кромка
        col = t;
        if (rich < .5 && i == 4) col = mix(col, A, smoothstep(.0052, .0042, d));
    }
    return col;
}
