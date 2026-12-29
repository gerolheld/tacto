#version 440
// Шары на бумаге в точку. Всё считается формулами, без шагов по лучу, поэтому дёшево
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
    float snap;      // сбой, 0..1
    float seed;
    float lamp;      // 1 светлая тема
    vec4 b0; vec4 b1; vec4 b2; vec4 b3; vec4 b4;   // шары: место и радиус
    vec4 spot;       // пятнышко на красном шаре
    float aa;
    vec2 shift;      // середина стола занята: сцена отъезжает к краю
};
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }

float edge = 9.;     // сколько точек экрана до ближайшего края: сглаживаем только края, внутри хватает одного отсчёта
vec4 ball(int i) { return i == 0 ? b0 : i == 1 ? b1 : i == 2 ? b2 : i == 3 ? b3 : b4; }
float shadow(vec3 p, vec3 l, vec4 s) { vec3 o = p - s.xyz; float b = dot(o, l), c = dot(o, o) - s.w * s.w, h = b * b - c; float d = sqrt(max(0., s.w * s.w - h)) - s.w, k = -b - sqrt(max(h, 0.)); return k < 0. ? 1. : smoothstep(0., 1., 2.5 * 5.5 * d / k + .08); }
float occ(vec3 p, vec3 n, vec4 s) { vec3 d = s.xyz - p; float l = length(d), nl = dot(n, d / l), h = l / s.w, k = clamp(.5 * (nl * h + 1.), 0., 1.); return k * k * (3. - 2. * k) / (h * h) * step(1., h * 1.02); }
vec3 shade(vec2 uv) {
    vec3 paper = mix(lin(base) * 1.5 + .022, mix(lin(base), vec3(1.), .62) * vec3(.93, .92, .905), lamp), hot = lin(accent);
    vec3 ro = vec3(0., 2.5, -6.2), f = normalize(vec3(.25, .75, 0.) - ro), r = normalize(cross(vec3(0, 1, 0), f)), u = cross(f, r), rd = normalize(uv.x * r - uv.y * u + 2.5 * f);
    float a = .52 * sin(t * .11), ca = cos(a), sa = sin(a); vec3 l = normalize(vec3(-.62 * ca + .42 * sa, .8, -.42 * ca - .62 * sa));   // солнце медленно ходит, за ним тени
    float T = -ro.y / rd.y; int id = -1;
    for (int i = 0; i < 5; i++) { vec4 s = ball(i); vec3 o = ro - s.xyz; float b = dot(o, rd), h = b * b - dot(o, o) + s.w * s.w; edge = min(edge, abs(sqrt(max(s.w * s.w - h, 0.)) - s.w) * 2.5 * res.y / max(-b, .1)); if (h > 0.) { float k = -b - sqrt(h); if (k > 0. && k < T) { T = k; id = i; } } }
    vec3 p = ro + rd * T, n = id < 0 ? vec3(0, 1, 0) : normalize(p - ball(id).xyz);
    float sh = 1., ao = 1.; vec3 glow = vec3(0.);
    for (int i = 0; i < 5; i++) if (i != id) { vec4 s = ball(i); sh *= shadow(p + n * .002, l, s); float k = clamp(occ(p, n, s), 0., 1.); ao *= 1. - k; if (i == 1) glow = hot * k * .55; }
    float dif = max(dot(n, l), 0.); vec3 sun = vec3(1.02, .99, .95) * .84, sky = vec3(.36, .375, .40); sun *= mix(.80, 1., lamp); sky *= mix(.42, 1., lamp);       // тёмная тема: та же студия, но свет приглушён
    if (id < 0) {
        float far = smoothstep(.2, 9., p.z); vec3 alb = paper;
        vec2 g = p.xz / .17, c = (floor(g) + .5) * .17; float w = T / (2.5 * res.y) / .17 * (.6 + .5 / max(-rd.y, .08));
        vec3 cd = normalize(cur.x * r - cur.y * u + 2.5 * f); vec2 cp = (ro - cd * ro.y / cd.y).xz; float wave = near_ * exp(-dot(c - cp, c - cp) * 3.2);
        float q = length(c - b1.xz) - (1. - beat) * 3.4; wave += beat * smoothstep(0., .18, 1. - beat) * .9 * exp(-q * q * 9.);
        float R = .13 + .15 * min(wave, 1.); alb = mix(alb, mix(lin(ink), hot, clamp(wave * 1.2 - .25, 0., 1.)), smoothstep(R + w, R - w, dotd(fract(g) - .5)) * (.42 + .4 * min(wave, 1.)) * smoothstep(5.2, 1., p.z));
        vec3 col = alb * (dif * sh * sun + ao * sky) + glow * alb;
        return mix(col, paper * mix(.99, .70, smoothstep(-.2, -.52, uv.y)), far);
    }
    vec3 alb = id == 1 ? hot * 1.05 : mix(vec3(.62, .615, .61), vec3(.92, .915, .9), lamp); if (id == 1) alb = mix(alb, vec3(.93), smoothstep(.955, .962, dot(n, spot.xyz)));
    ao *= mix(.42, 1., smoothstep(-1., .3, n.y));
    vec3 col = alb * (dif * sh * sun + ao * sky * (.72 + .28 * n.y) + .30 * paper * clamp(-n.y * .6 + .4, 0., 1.) * mix(.35, 1., smoothstep(0., .5, p.y / ball(id).w))) + glow * alb;
    vec3 hv = normalize(l - rd); col += pow(max(dot(n, hv), 0.), id == 1 ? 90. : 26.) * sh * (id == 1 ? .55 : .09); return col + pow(1. - max(dot(n, -rd), 0.), 4.) * .12 * ao;
}
void main() {
    vec2 px = qt_TexCoord0 * res; vec3 s = pow(clamp(shade((px - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2)); int n = int(aa + .5);
    if (n > 1 && edge < 1.) { s = vec3(0.);
    for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) s += pow(clamp(shade((px + (vec2(i, j) + .5) / float(n) - .5 - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    s /= float(n * n); }
    s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
