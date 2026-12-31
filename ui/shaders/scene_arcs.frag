#version 440
// Дуги: большие круги, срезанные краем экрана. Свет ходит по ним, как по шлифованному диску
#extension GL_GOOGLE_include_directive : enable
#include "still.glsl"
vec3 tone(int i) {
    if (rich > .5) { vec3 c = i == 0 ? mix(B, C2, .55) : i == 1 ? P : i == 2 ? C1 : i == 3 ? S : i == 4 ? A : mix(P, C1, .25); return mix(c, B, lamp > .5 ? .06 : .16); }
    float k = float(i) / 5.; return lamp > .5 ? mix(B * .97, vec3(.99), i % 2 == 0 ? .25 + .3 * k : .75 + .2 * k) : mix(B, I, i % 2 == 0 ? .010 + .012 * k : .028 + .050 * k);
}
vec3 disc(vec3 col, vec2 p, float r, int i, float turn) {
    float d = length(p) - r;
    if (d > 0.) return col * (1. - (.55 * exp(-d / .014) + .38 * exp(-d / .075)) * mix(.90, rich > .5 ? .30 : .28, lamp) * (.75 + .25 * dot(normalize(p), vec2(.7, .7))));
    float a = atan(p.y, p.x), sh = .5 + .5 * cos(2. * a + turn), sh2 = .5 + .5 * cos(a * 4. - turn * 1.7); vec3 t = tone(i);
    float f = mix(.45, 1.75, pow(sh, 1.6)) + .22 * sh2 - .11; t *= mix(1., f, rich > .5 ? .16 : mix(1., .09, lamp));
    return t + mix(I, vec3(1.), max(lamp, rich)) * exp(d / .0028) * (rich > .5 ? .16 : mix(.12, .10, lamp)) * (.25 + .75 * sh);
}
vec3 shade(vec2 uv) {
    vec2 c = uv - vec2(.80, .47); vec3 col = B; col = mix(col, mix(I, C2, rich), .008 * (1. - lamp) * exp(-dot(c, c) * 1.6));
    col = disc(col, c, .800, 0, .6); col = disc(col, c - vec2(.045, .02), .640, 1, 1.9); col = disc(col, c - vec2(.02, .055), .490, 2, 3.4);
    if (rich < .5) { float r = length(c - vec2(.02, .055)); col = mix(col, A, step(abs(r - .4345), .0030)); }
    col = disc(col, c - vec2(.07, .06), .345, 3, 4.6); col = disc(col, c - vec2(.05, .095), .205, 4, 5.7);
    // Малый круг отдельно, слева внизу: там его не закрывают ни часы, ни полоса
    vec2 m = uv - vec2(-.14, .25); float d = length(m) - .058;
    if (d < 0.) { float sh = .5 + .5 * cos(2. * atan(m.y, m.x) + 1.1); vec3 t = rich > .5 ? S : A; return t * mix(.80, 1.12, sh); }
    return col * (1. - (.5 * exp(-d / .010) + .3 * exp(-d / .05)) * mix(.8, .25, lamp));
}
