#version 440
// Высоты: линии, как на карте гор. Толщина у них одна при любой крутизне
#extension GL_GOOGLE_include_directive : enable
#include "still.glsl"
float hill(vec2 p, vec2 c, vec2 r, float a) { vec2 d = rot(a) * (p - c) / r; return exp(-dot(d, d)); }
float top(vec2 p) {
    p += .030 * vec2(sin(p.y * 7.1 + 1.2) + .5 * sin(p.y * 15.3), sin(p.x * 6.3 + .4) + .5 * sin(p.x * 13.1 + 2.));
    float h = .98 * hill(p, vec2(.47, -.02), vec2(.27, .20), .5) + .55 * hill(p, vec2(.74, .33), vec2(.24, .17), -.4) + .42 * hill(p, vec2(.20, .34), vec2(.22, .12), .25) + .36 * hill(p, vec2(.80, -.36), vec2(.28, .15), .1) + .20 * hill(p, vec2(-.45, .46), vec2(.40, .16), -.12) + .15 * hill(p, vec2(-.72, -.40), vec2(.34, .20), .5);
    return h - .30 * hill(p, vec2(.30, .12), vec2(.09, .07), .8) + .035 * sin(p.x * 5. + 1.) * sin(p.y * 6.);
}
vec3 shade(vec2 uv) {
    const float N = 17.; float e = .0015, h = top(uv), L = h * N; vec2 g = vec2(top(uv + vec2(e, 0.)) - h, top(uv + vec2(0., e)) - h) / e * N; float sl = max(length(g), .35);
    float id = floor(L + .5), d = abs(L - id) / sl * res.y, k = clamp(h, 0., 1.);      // d: точек экрана до ближайшей линии
    // Ступени чуть отличаются тоном: видно, где выше. Цветному стилю каждая высота своего цвета
    float st = clamp(floor(L + 1e-3) / N, 0., 1.); vec3 land = rich > .5 ? mix(mix(B, C2, smoothstep(.0, .30, st) * .55), mix(C1, S, smoothstep(.55, .95, st)), smoothstep(.22, .62, st)) : lamp > .5 ? mix(B, vec3(1.), st * .85) : mix(B, I, st * st * .045);
    float sun = clamp(dot(normalize(vec3(-g / N * .55, 1.)), normalize(vec3(-.6, -.6, .75))), 0., 1.); land *= mix(1., mix(.55, 1.30, sun), rich > .5 ? .35 : mix(.55, .13, lamp));
    bool big = mod(id, 5.) < .5; float w = (big ? 1.25 : .62) * res.y / 1080.; w = max(w, .5);
    float a = step(d, w) * (big ? 1. : .62) * mix(mix(.16, .34, lamp), .80, smoothstep(.05, .75, k)) * (rich > .5 ? .55 : 1.); vec3 pen = rich > .5 ? mix(I, vec3(1.), lamp < .5 ? 0. : .0) : I;
    vec3 col = mix(land, pen, a); if (id == 13.) col = mix(land, A, step(d, w * 1.9));
    vec2 q = uv - vec2(.4665, -.022); return mix(col, A, step(dotd(q / .0175), .5));
}
