#version 440
// «Пластилин»: пухлый кусок глины. Край мягко гнётся, сверху блик, снизу цветная тень. Нажали: расплющился
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float grow;       // запас вокруг: туда ложится тень
    float press;      // 0..1 нажато
    float sunk;       // 1 углубление
    float dark;       // 1 тёмный вид
    float seed;
    vec2 px;          // размер поверхности без запаса
    vec4 radii;       // верх-лево, верх-право, низ-право, низ-лево
    vec4 fill;
    vec4 ink;
    vec4 back;
};
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
vec3 raw(vec4 c) { return c.rgb / max(c.a, .001); }
float cover(float d) { return clamp(.5 - d, 0., 1.); }
float box(vec2 p, vec2 lo, vec2 hi) {
    vec2 c = p - (lo + hi) * .5, h = (hi - lo) * .5; float r = c.x < 0. ? (c.y < 0. ? radii.x : radii.w) : (c.y < 0. ? radii.y : radii.z);
    vec2 d = abs(c) - h + r; return length(max(d, 0.)) + min(max(d.x, d.y), 0.) - r;
}
vec4 over(vec4 u, vec3 c, float a) { a = clamp(a, 0., 1.); return vec4(c * a, a) + u * (1. - a); }

float lump(vec2 p, float fat) { float w = min(px.x, px.y); return box(p, vec2(-fat * .7, 0.), px + vec2(fat * .7, 0.)) - (sin(p.x * .031 + seed) + sin(p.y * .037 + seed * 1.7) + sin((p.x + p.y) * .019 + seed * .6)) * mix(.12, .75, smoothstep(30., 200., w)) - fat * .25; }
void main() {
    vec2 p = qt_TexCoord0 * (px + 2. * grow) - grow; float small = min(px.x, px.y), big = smoothstep(40., 190., small), fat = press * 2.2 * (1. - sunk), d = lump(p, fat), in_ = cover(d);
    vec3 body = raw(fill), deep = pow(body, vec3(1.7)) * mix(.78, .5, dark); vec4 o = vec4(0.);
    float tall = mix(2.5, 8., big) * (1. - .6 * press);
    if (sunk < .5) o = over(o, mix(deep, body * .55, .35), (1. - smoothstep(-tall * .6, tall * 1.35, lump(p - vec2(0., tall * .8), fat))) * mix(.42, .62, dark));
    // толщина края: нормаль уходит в стороны на полосе шириной R
    float R = min(small * .5, mix(9., 24., big)), t = clamp(1. + d / R, 0., 1.), e = .75; vec2 g = vec2(lump(p + vec2(e, 0), fat) - lump(p - vec2(e, 0), fat), lump(p + vec2(0, e), fat) - lump(p - vec2(0, e), fat)); g /= max(length(g), .001);
    float edge = t * t, lit = dot(g, normalize(vec2(-.45, -.9))) * edge;             // 1 край смотрит на свет
    if (sunk > .5) lit = -lit * .8;
    vec3 c = body; c = mix(c, vec3(1.), max(lit, 0.) * mix(.50, .24, dark) * (1. - .45 * press)); c = mix(c, deep, max(-lit, 0.) * mix(.62, .7, dark));
    // мягкий блик лежит полоской у верхнего края
    float band = exp(-pow((-d - R * .42) / (R * .17), 2.)) * smoothstep(.35, .95, dot(g, normalize(vec2(-.35, -.94)))); c = mix(c, vec3(1.), band * mix(.62, .30, dark) * (1. - sunk) * (1. - .6 * press));
    // отпечаток пальца, едва видно, только на больших кусках
    vec2 at = px * vec2(.16 + .7 * h2(vec2(seed, 3.)), .2 + .6 * h2(vec2(seed, 4.))), q = p - at; float turn = seed; q = mat2(cos(turn), sin(turn), -sin(turn), cos(turn)) * q; q.y *= .72; float rr = length(q + vec2(0., 5.) + 2.2 * vec2(ns(q * .09 + seed), ns(q * .09 - seed)));
    c = mix(c, deep, big * (1. - sunk) * smoothstep(30., 17., length(q)) * smoothstep(.1, .8, sin(rr * 1.45)) * .085); c += (ns(p * .05 + seed) - .5) * .018 * big;
    o = over(o, clamp(c, 0., 1.), in_ * fill.a); fragColor = o * qt_Opacity;
}
