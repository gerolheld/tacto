#version 440
#extension GL_GOOGLE_include_directive : require
// Иглы: поле стержней с плоскими шляпками. По ним идёт рельеф, под мышью вмятина, под музыку от красной расходятся мягкие волны
#include "scene.glsl"
#include "pins.glsl"
layout(binding = 2) uniform sampler2D pinmap;
float high(vec2 id) { vec2 q = id + AT; if (min(q.x, q.y) < 0. || max(q.x, q.y) > 63.) return tall(id); vec2 v = texture(pinmap, (q + .5) / 64.).rg; return v.r + v.g / 255.; }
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
    dim = mix(pool, 1., lamp); return mix(mix(bg * .5 + .0006, col, clamp(pool * 1.25 + .018, 0., 1.)), mix(bg * 1.02, col, clamp(.12 + pool * 1.15, 0., 1.)), lamp);
}
