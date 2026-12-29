#version 440
// Срез: шар из ломтей, цвета расходятся по краям. Ломти ездят, под курсором сходятся, при сбое рвутся
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 1) in vec4 s0;
layout(location = 2) in vec4 s1;
layout(location = 3) in vec4 s2;
layout(location = 4) in vec4 s3;
layout(location = 5) in vec4 s4;
layout(location = 6) in vec4 s5;
layout(location = 7) in vec4 s6;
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
    float pump;      // тот же удар с разгоном
};
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }

const float HH = .205, HF = .0905, RR = 1.12;
vec4 pair(int k) { return k == 0 ? s0 : k == 1 ? s1 : k == 2 ? s2 : k == 3 ? s3 : k == 4 ? s4 : k == 5 ? s5 : s6; }
vec2 slot(int i) { int k = i + 6; vec4 v = pair(k / 2); return k % 2 == 0 ? v.xy : v.zw; }
float edge = 9.;     // сколько точек экрана до ближайшего края: сглаживаем только края
float soft = .866;   // строки экрана: столько оставляло от них сглаживание всего кадра
void rim(float f, bool on) { float w = fwidth(f); if (on) edge = min(edge, abs(f) / max(w, 1e-6)); }
vec3 shade(vec2 uv) {
    vec3 A = lin(splitA), B = lin(splitB), bg0 = lin(base), dark = mix(lin(base) * .9, mix(A, B, .5) * .20 + .02, lamp);
    vec3 ro = vec3(-1.05, .55, -5.4), f = normalize(vec3(-1.05, .02, 0.) - ro), r = normalize(cross(vec3(0, 1, 0), f)), u = cross(f, r), rd = normalize(uv.x * r - uv.y * u + 1.75 * f); if (abs(rd.y) < 1e-4) rd.y = 1e-4;
    vec2 q = uv - vec2(.36, .0); float hz = exp(-3. * dot(q, q)); vec3 bg = bg0 + (A * smoothstep(.45, -.55, q.x) + B * smoothstep(-.45, .55, q.x)) * hz * mix(.030, .10, lamp);
    float T = 1e3; int id = -9; bool cap = false;
    for (int i = -5; i <= 5; i++) {
        vec2 o = slot(i); vec3 e = ro - vec3(o.x, 0., o.y); float b = dot(e, rd), hh = b * b - dot(e, e) + RR * RR, h = sqrt(max(hh, 0.));
        float y = float(i) * HH, t0 = (y - HF - ro.y) / rd.y, t1 = (y + HF - ro.y) / rd.y, lo = min(t0, t1), en = max(-b - h, lo), ex = min(-b + h, max(t0, t1));
        rim(hh, true); rim(-b - h - lo, hh > 0.); rim(ex - en, hh > 0.); if (hh > 0. && en < ex && en < T) { T = en; id = i; cap = en > -b - h; }
    }
    vec3 col = bg;
    if (id > -9) {
        vec2 o = slot(id); vec3 p = ro + rd * T, c = vec3(o.x, 0., o.y), n = cap ? vec3(0., -sign(rd.y), 0.) : (p - c) / RR; float y = float(id) * HH, ao = 1.;
        for (int s = -1; s <= 1; s += 2) { int j = id + s; vec2 oj = slot(j); float yj = float(j) * HH - float(s) * HF, rj = sqrt(max(RR * RR - yj * yj, 0.)), in_ = rj - length(p.xz - oj); if (cap) { if (float(s) == n.y) ao *= 1. - .93 * smoothstep(-.20, .05, in_) * step(.01, rj); } else ao *= 1. - .6 * smoothstep(-.01, .16, in_) * exp(-(HF - float(s) * (p.y - y)) / .055); }
        if (cap) { float g = length(p.xz - c.xz); float ring = smoothstep(.34, .10, abs(fract(g * 14. - t * .12) - .5)); col = mix(dark, mix(A, B, smoothstep(-.9, .9, p.x - c.x)), (.16 + .5 * ring) * ao); }
        else {
            float la = pow(max(dot(n, normalize(vec3(-.95, .25, -.12))), 0.), 1.5), lb = pow(max(dot(n, normalize(vec3(.95, .12, -.15))), 0.), 1.5), fr = pow(1. - max(dot(n, -rd), 0.), 2.5);
            col = mix(dark, A, clamp(la * 1.1 + fr * .5 * step(n.x, 0.), 0., 1.)); col = mix(col, B, clamp(lb * 1.2 + fr * .55 * step(0., n.x), 0., 1.)); col = mix(dark * .5, col, mix(.25, 1., ao));
            float an = atan(p.z - c.z, p.x - c.x) / 6.2831853 * 72. + t * (h1(float(id) + 2.) - .5) * 2.2; float on = step(.80, h1(floor(an) + float(id) * 13.)); float yy = abs(p.y - y + HF * .45); col += on * smoothstep(.36, .30, abs(fract(an) - .5)) * smoothstep(.012, .007, yy) * (.10 + .75 * col) * 1.1;   // насечки едут по кругу
        }
        col += (cap ? 0. : 1.) * smoothstep(.010, .0, HF - abs(p.y - y)) * .10 * (A + B) * ao;
    }
    if (snap > .01) for (int i = 0; i < 9; i++) { float k = float(i) + seed * 3.; vec2 b = vec2(.36 + (h1(k * 1.3) - .5) * 1.3, (h1(k * 2.9) - .5) * .8), z = vec2(.02 + .16 * pow(h1(k * 5.), 2.), .002 + .010 * h1(k * 6.)), d = abs(uv - b) - z; float m = max(d.x, d.y); if (abs(m) * res.y < 1.) edge = 0.; if (m < 0.) col = mix(col, h1(k * 9.) > .5 ? A : B, .75 * snap); }
    return col * (1. - .055 * soft * (1. - lamp) * (.5 + .5 * sin(uv.y * res.y * 2.0944)));
}
void main() {
    vec2 px = qt_TexCoord0 * res; vec3 s = pow(clamp(shade((px - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    // Край: к середине добавляем ещё три отсчёта вокруг неё, сама середина уже посчитана
    if (aa > 1.5 && edge < 1.) { soft = 1.;
        for (int i = 0; i < 3; i++) s += pow(clamp(shade((px + (i == 0 ? vec2(-.375, -.125) : i == 1 ? vec2(.125, -.375) : vec2(.25, .375)) - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
        s /= 4.;
    }
    s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
