#version 440
// «Пластилин»: крупные комки слипаются и делятся. Курсор тыкает в них ямку, смена стола качает
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // размер экрана в точках
    float t;         // время сцены
    vec4 base;       // цвета темы
    vec4 ink;
    vec4 accent;
    vec4 solid;
    vec4 paper;
    vec4 splitA;
    vec4 splitB;
    float kick;      // смена стола: толчок и затухание
    vec2 cur;        // курсор, как uv
    float near_;     // 1: курсор над столом
    float beat;      // удар музыки, гаснет
    float lamp;      // 1 светлая тема
    vec2 shift;
    vec4 m0;         // насколько раздался каждый комок, семь штук
    vec4 m1;         // w: качание в такт
};
float swell(int k) { return k < 4 ? m0[k] : m1[k - 4]; }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }

vec4 lump(int k) {
    float i = float(k), a = t * (.10 + .021 * i) + i * 2.4; vec2 p = vec2(cos(a) * (.30 + .10 * h1(i + 2.)), sin(a * 1.23 + i) * (.20 + .08 * h1(i + 5.))) + vec2(.10 + (h1(i + 8.) - .5) * .5, (h1(i + 12.) - .5) * .30) ;
    p.x += kick * (.05 + .10 * h1(i + 21.)); float r = .115 + .075 * h1(i + 31.) + swell(k) * .030; p += m1.w * vec2(.020, .007) * (k % 2 == 0 ? 1. : -.7) * (.6 + .8 * h1(i + 41.)); return vec4(p, r, i);
}
vec4 lumps[7];      // где комки: оба поля смотрят на одни и те же, считаем один раз на точку
vec3 tone(float i) { return i < 1. ? solid.rgb : i < 2. ? splitA.rgb : i < 3. ? splitB.rgb : i < 4. ? mix(solid.rgb, paper.rgb, .55) : i < 5. ? accent.rgb : i < 6. ? mix(splitB.rgb, splitA.rgb, .45) : mix(solid.rgb, splitA.rgb, .5); }
// Поле комков: расстояние до края (внутри больше нуля), слитое мягко. xy куда к середине, z расстояние
vec4 field(vec2 uv, out vec3 c) {
    const float K = .042; float w = 0., wc = 0.; vec2 g = vec2(0.); c = vec3(0.);
    for (int k = 0; k < 7; k++) { vec4 l = lumps[k]; vec2 q = uv - l.xy; q += .010 * sin(q.yx * 15. + l.w * 3.); float r = length(q) + 1e-4, e = exp((l.z - r) / K), m = e * e; w += e; g -= q / r * e; c += tone(l.w) * m; wc += m; }
    c /= max(wc, 1e-9); return vec4(g / max(w, 1e-9), K * log(max(w, 1e-9)), 0.);
}
void main() {
    for (int k = 0; k < 7; k++) lumps[k] = lump(k);
    vec2 uv = (qt_TexCoord0 * res - .5 * res) / res.y - shift; float px = 1.2 / res.y; vec3 c, cs; vec2 pq = uv - cur; float dent = near_ * exp(-dot(pq, pq) / .0040);
    vec4 f = field(uv, c); float d = f.z, in_ = smoothstep(-px, px, d); vec3 bg = vec3(0.), b = vec3(0.);
    // Под комком не видно бумаги с тенью, на бумаге не видно комка: считаем только то, что видно
    if (in_ < 1.) {
        bg = mix(base.rgb, base.rgb * mix(1.25, .93, lamp), qt_TexCoord0.y); bg *= 1. + (ns(uv * vec2(7., 22.)) - .5) * .035 + (ns(uv * 60.) - .5) * .015;
        float sd = field(uv - vec2(.016, .040), cs).z; bg = mix(bg, pow(mix(bg, cs, .35), vec3(1.5)), smoothstep(-.075, .03, sd) * mix(.8, .5, lamp));
    }
    if (in_ > 0.) {
        float R = .115, k = clamp(1. - d / R, 0., 1.), len = length(f.xy); vec2 dir = f.xy / max(len, .001) * smoothstep(0., .5, len);
        vec3 n = vec3(-dir * k * k * (1.6 - .6 * k), sqrt(max(.02, 1. - k * k)) + .10); n.xy += pq * dent * 16.; n.xy += (vec2(ns(uv * 21.), ns(uv * 21. + 9.)) - .5) * .07; n = normalize(n);
        vec3 L = normalize(vec3(-.45, -.72, .70)); float dif = max(dot(n, L), 0.), spec = pow(max(dot(n, normalize(L + vec3(0., 0., 1.))), 0.), 22.);
        b = mix(pow(c, vec3(1.7)) * mix(.55, .74, lamp), c, smoothstep(.05, .66, dif)); b = mix(b, mix(c, vec3(1.), .5), smoothstep(.74, 1., dif) * .42); b += spec * mix(.10, .18, lamp); b *= 1. - dent * .10;
    }
    vec3 o = mix(bg, b, in_); o += (h2(qt_TexCoord0 * res) - .5) / 200.; fragColor = vec4(clamp(o, 0., 1.), 1.) * qt_Opacity;
}
