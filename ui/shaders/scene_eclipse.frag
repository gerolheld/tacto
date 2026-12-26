#version 440
// Затмение: чёрный шар, вокруг него корона из точек. Под музыку она дышит, луч смотрит на курсор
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
    float pump;      // тот же удар с разгоном
};
layout(binding = 1) uniform sampler2D wave;   // полосы звука
vec3 lin(vec4 c) { return pow(c.rgb, vec3(2.2)); }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float dotd(vec2 f) { return mix(length(f), max(abs(f.x), abs(f.y)) * 1.08, square); }

float band(float a) { float x = clamp(abs(a) / 3.14159265, 0., 1.) * 31.; float i = floor(x), k = x - i; return mix(texture(wave, vec2((i + .5) / 32., .5)).r, texture(wave, vec2((min(i + 1., 31.) + .5) / 32., .5)).r, k); }
vec3 shade(vec2 uv) {
    vec3 bg = lin(base), in_ = lin(ink), hot = lin(accent); float R = .44; vec2 c = vec2(.36 + kick * .05 + .006 * sin(t * .13), .10 + .008 * sin(t * .17 + 1.));
    float a0 = -.72 + .34 * sin(t * .09); vec2 to = cur - c; float mid = -.475, at = mod(atan(to.y, to.x) - mid + 3.14159265, 6.2831853) - 3.14159265;
    // Напротив света и в самой середине шара направления нет: там луч плавно отпускает курсор, иначе он перескакивает с края на край
    float hold = near_ * .85 * smoothstep(3.14, 1.9, abs(at)) * smoothstep(.02, .22, length(to)); a0 = mix(a0, mid + clamp(at, -.775, .775), hold); vec2 ld = vec2(cos(a0), sin(a0));
    vec2 q = uv - c; float r = length(q); float s = .0125; vec2 id = floor(uv / s), cc = (id + .5) * s, f = (uv - cc) / s, qc = cc - c; float rc = length(qc), an = dot(qc / rc, ld);
    float th = atan(qc.y, qc.x), rel = mod(th - a0 + 3.14159265, 6.2831853) - 3.14159265; vec2 dir = qc / rc;
    float ray = .62 + .85 * ns(dir * 2.6 + vec2(t * .10, rc * 2.2 - t * .16)) * (.6 + .8 * ns(dir * 6. - vec2(t * .07, t * .05) + rc));
    float snd = band(rel); float glow = exp(-(rc - R) * (5.6 - 1.5 * snd - .5 * pump)) * smoothstep(-.78, 1., an) * ray * (1. + .55 * snd + .18 * pump);
    float ring = exp(-pow((rc - R - (1. - beat) * .55) * 11., 2.)) * beat * smoothstep(0., .18, 1. - beat) * .30; glow += ring; glow *= .03 + .97 * smoothstep(-.16, .26, cc.x - shift.x * .75);
    float rd = .47 * clamp(pow(glow, .62) * 1.1, 0., 1.) * smoothstep(R - .002, R + .012, rc); float w = .8 / (res.y * s); float d = smoothstep(rd + w, rd - w, dotd(f)) * step(.035, rd);
    float g = clamp(glow * 1.4, 0., 1.); vec3 glw = mix(in_, hot, lamp); vec3 dc = mix(mix(bg, glw, .32), glw, g);      // на светлом корона цветная: чёрные точки выглядели грязью
    float hotk = smoothstep(.955, .992, an) * smoothstep(R + .13 + .05 * snd, R + .02, rc); dc = mix(dc, hot * 1.25, hotk);
    vec3 col = bg + in_ * .003 * exp(-max(r - R, 0.) * 2.2) * smoothstep(-.6, 1., dot(q / max(r, 1e-4), ld)); col = mix(col, dc, d * (.2 + .8 * g));
    float z = sqrt(max(R * R - r * r, 0.)) / R; vec3 n = vec3(q / R, z); float rim = pow(1. - z, 3.) * smoothstep(-.1, 1., dot(q / max(r, 1e-4), ld));
    vec3 body = bg * .8 + in_ * .5 * rim + in_ * .010 * max(dot(n, normalize(vec3(ld, .5))), 0.) + hot * .35 * rim * smoothstep(.90, 1., dot(q / max(r, 1e-4), ld));
    // На светлом диск это жемчужина: светлая со стороны луча, с цветным краем и мягкой тенью
    float lit = dot(n, normalize(vec3(ld, .62))); vec3 pearl = mix(bg * .74, mix(bg, vec3(1.), .82), smoothstep(-.35, .95, lit)) + hot * .10 * smoothstep(.2, 1., rim) + vec3(.10) * pow(max(dot(n, normalize(vec3(ld, 1.7))), 0.), 40.);
    pearl = mix(pearl, mix(bg, hot, .55), rim * .8); body = mix(body, pearl, lamp); col *= 1. - lamp * .16 * smoothstep(.16, 0., r - R) * smoothstep(.3, -1., dot(q / max(r, 1e-4), ld));
    return mix(col, body, smoothstep(R + .0012, R - .0012, r));
}
void main() {
    vec2 px = qt_TexCoord0 * res; vec3 s = vec3(0.); int n = int(aa + .5);
    for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) s += pow(clamp(shade((px + (vec2(i, j) + .5) / float(n) - .5 - .5 * res) / res.y - shift), 0., 1.), vec3(1. / 2.2));
    s /= float(n * n); s += (h2(px + .5) + h2(px + 71.7) - 1.) / 255.;     // шум прячет ступени на плавных переходах
    fragColor = vec4(s, 1.) * qt_Opacity;
}
