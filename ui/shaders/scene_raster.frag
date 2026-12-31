#version 440
// Растр: крупные точки растут к углу и смыкаются, как в журнальной печати
#extension GL_GOOGLE_include_directive : enable
#include "still.glsl"
// Насколько тёмное место: волна идёт из дальнего угла
float ton(vec2 p, float o) { vec2 c = vec2(.98, .62); float d = length((p - c) * vec2(.80, 1.)), w = .055 * sin(p.x * 4.2 - p.y * 3. + o) + .030 * sin(p.x * 7.7 + p.y * 6.1 + o * 2.3); return clamp(1.12 - (d + w) / .86, 0., 1.); }
float screen(vec2 uv, float cell, float a, float o, float gain) { vec2 q = rot(a) * uv / cell, id = floor(q) + .5; float t = ton(rot(-a) * id * cell, o); return step(dotd(q - id), .76 * pow(t, .80) * gain * step(.035, t)); }
vec3 shade(vec2 uv) {
    float glow = ton(uv, 0.); vec3 col = B;
    if (rich > .5) {
        // Два прогона краски под разным углом: где легли вместе, цвет третий
        float a = screen(uv, .046, .785, 0., 1.), b = screen(uv + vec2(.012, .03), .046, .262, 1.9, .82), c = screen(uv, .046, .785, 0., .36);
        col = mix(col, C2, glow * .35); col = mix(col, C1, a * .95); col = mix(col, mix(S, a > .5 ? S * C1 : S, .35), b * .95); return mix(col, A, c * smoothstep(.25, .55, glow));
    }
    col = mix(col, I, glow * glow * mix(.050, .035, lamp));
    float cell = .040, on = screen(uv, cell, .785, 0., 1.); vec2 id = floor(rot(.785) * uv / cell);
    vec3 pen = mix(I, B, lamp > .5 ? .06 : mix(.70, .06, smoothstep(.05, .75, glow)));
    if (id == vec2(6., 12.) || id == vec2(10., 9.) || id == vec2(3., 10.)) pen = A;
    return mix(col, pen, on);
}
