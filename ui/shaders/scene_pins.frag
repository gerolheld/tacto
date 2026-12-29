#version 440
#extension GL_GOOGLE_include_directive : require
// Иглы: поле стержней с плоскими шляпками. По ним идёт рельеф, под мышью вмятина, под музыку от красной расходятся мягкие волны
#include "scene.glsl"
const float P = .205, R = .083, TOP = .84;
const vec2 HOT = vec2(6., -2.);
float high(vec2 id) {
    vec2 c = id * P; float h = .30 + .10 + .15 * sin(c.x * 1.05 - c.y * .55 + t * .11 + 1.7 * sin(c.y * .9 - t * .09 + .6)) + .17 * sin(c.x * 1.25 + c.y * .7 - t * .42) + .07 * sin(c.y * 2.6 - c.x * .8 + t * .31);
    h = .40 + (h - .40) * (1. - .4 * m0.x);      // под музыку место отдаём её волнам, иначе вершины упираются в потолок
    // След мыши: одна ложбинка вдоль пяти звеньев, а не пять вмятин. Отдельные вмятины на скорости разъезжались, и игла прыгала под каждой
    if (near_ > .004) { float dip = 0.; for (int i = 0; i < 4; i++) { vec4 a = i == 0 ? b0 : i == 1 ? b1 : i == 2 ? b2 : b3, b = i == 0 ? b1 : i == 1 ? b2 : i == 2 ? b3 : b4; vec2 e = b.xy - a.xy, o = c - a.xy; float k = clamp(dot(o, e) / max(dot(e, e), 1e-6), 0., 1.); o -= e * k; float q = dot(o, o); if (q < .9) dip = max(dip, mix(a.z, b.z, k) * exp(-q * 5.5)); } h -= dip * .5; }
    h += kick * .55 * sin(c.x * 1.35 + .6);
    // Музыка: из громкости берём только размах, сами волны едут ровно. Поэтому ни удар, ни смена полосы не дёргают иглы
    vec3 m = m0.xyz; if (m.x + m.y + m.z > .003) { float q = length(c - HOT * P); h += m.x * .38 * sin(q * 2.1 - m0.w) * smoothstep(0., .5, q) / (1. + q * .22) + m.y * .18 * sin(c.x * 1.9 + c.y * 1.3 + m0.w) + m.z * .06 * sin(c.x * 3.1 - c.y * 2.7 - m0.w * 2.); }
    if (id == HOT) h = max(h + .20, .62); return clamp(h, .02, TOP);
}
vec3 shade(vec2 uv) {
    vec3 bg = lin(base), hot = lin(accent); vec3 ro = vec3(-1.15, 3.55, -3.0), at = vec3(.55, .2, .62), f = normalize(at - ro), r = normalize(cross(vec3(0, 1, 0), f)), u = cross(f, r), rd = normalize(uv.x * r - uv.y * u + 1.72 * f);
    vec3 l = normalize(vec3(.62, .62, .48)); float t0 = (TOP + .02 - ro.y) / rd.y;      // чуть выше самых высоких, иначе по их шляпкам рябь
    vec3 p = ro + rd * t0; vec2 id = floor(p.xz / P + .5), st = sign(rd.xz), inv = 1. / abs(rd.xz), nx = (((id + .5 * st) * P - p.xz) * st) * inv, dl = P * inv;
    float a = dot(rd.xz, rd.xz), end = -(TOP + .02) / rd.y, go = 0.; vec3 floor_ = mix(bg * .5 + .0012, bg * .55, lamp), col = floor_; float T = t0 + end;
    for (int i = 0; i < 16 && go < end; i++) {
        vec2 c = id * P, o = p.xz - c; float b = dot(o, rd.xz), h = b * b - a * (dot(o, o) - R * R);
        float near = go + t0, wd = near / (1.72 * res.y); float ed0 = abs(sqrt(max(dot(o, o) - b * b / a, 0.)) - R) / wd; if (ed0 < 1. && p.y + rd.y * (-b / a) < high(id)) edge = ed0;
        if (h > 0.) {
            h = sqrt(h); float e = (-b - h) / a, x = (-b + h) / a, H = high(id); float y = p.y + rd.y * e; bool red = id == HOT;
            vec3 cap = red ? hot * 1.35 : mix(vec3(.66, .655, .635), vec3(.93, .925, .91), lamp), leg = red ? hot * .8 : mix(vec3(.030), vec3(.60, .595, .585), lamp);
            float k = (H - p.y) / rd.y;      // шляпка
            if (k > e - .02 && k < x + .02) { vec2 v = (p.xz + rd.xz * k - c); edge = min(edge, abs(length(v) - R) / wd * max(-rd.y, .3)); }
            if (y > H && k < x) {
                vec2 q = (p.xz + rd.xz * k - c) / R; float sh = 1.; for (int j = 1; j < 4; j++) { vec2 n = floor(id + l.xz / length(l.xz) * float(j) * 1.05 + .5); sh = min(sh, 1. - .62 * smoothstep(0., .16, high(n) - H - float(j) * P * .86)); }
                float lift = smoothstep(.02, .78, H); col = cap * (red ? 1. : mix(mix(.10, 1., lift * lift), mix(.62, 1., lift), lamp)) * mix(sh, 1., .15); float ed = dot(q, q); col *= 1. - .22 * smoothstep(.72, 1., ed); col += .10 * smoothstep(.62, .95, ed) * max(0., dot(normalize(q + 1e-4), normalize(l.xz))) * lift; T = t0 + k; break;
            }
            if (y <= H && y > 0.) {
                vec3 n = vec3((p.xz + rd.xz * e - c) / R, 0.).xzy; float ao = smoothstep(H - .62, H + .02, y); col = leg * (.10 + .55 * max(dot(n, l), 0.) + .22 * max(dot(n, normalize(vec3(-.7, .2, -.6))), 0.)) * mix(.08, 1.25, ao * ao) + floor_ * (red ? .06 : .4);
                col += cap * .25 * smoothstep(H - .018, H - .004, y); T = t0 + e; break;
            }
        }
        if (nx.x < nx.y) { go = nx.x; nx.x += dl.x; id.x += st.x; } else { go = nx.y; nx.y += dl.y; id.y += st.y; }
    }
    vec3 w = ro + rd * T; vec2 far = uv + shift * .6 - vec2(.52, .16); float pool = exp(-dot(far * vec2(1.35, 1.75), far * vec2(1.35, 1.75)));      // круг света, дальше темнота
    return mix(mix(bg * .5 + .0006, col, clamp(pool * 1.25 + .018, 0., 1.)), mix(bg * 1.02, col, clamp(.12 + pool * 1.15, 0., 1.)), lamp);
}
