#version 440
// Сетка для расстановки: точки в узлах, у курсора растут, под виджетом краснеют.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float unit;       // шаг узлов, px
    float major;      // шаг крупной ячейки, px
    float gap;
    float square;
    float hot;        // 0..1: насколько видна цель
    float reach;      // радиус влияния курсора
    float bad;        // 1: место занято
    vec2 px;
    vec2 cursor;
    vec4 goal;        // x y w h
    vec4 ink;
    vec4 accent;
};
void main() {
    vec2 p = qt_TexCoord0 * px;
    vec2 o = vec2((major - gap) * 0.5);
    vec2 c = floor((p - o) / unit + 0.5) * unit + o;
    vec2 m = abs(mod(c - o + major * 0.5, major) - major * 0.5);
    float big = 1.0 - step(1.0, m.x + m.y);
    float near = exp(-pow(length(c - cursor) / reach, 2.0));
    vec2 e = abs(c - (goal.xy + goal.zw * 0.5)) - goal.zw * 0.5;
    float in_ = hot * (1.0 - smoothstep(-1.0, 3.0, max(e.x, e.y)));
    float r = min(unit * 0.42, mix(1.6, 2.8, big) + near * 4.0 + in_ * 2.2);
    vec2 q = abs(p - c);
    float d = mix(length(q), max(q.x, q.y), square);
    float a = (1.0 - smoothstep(r - 0.7, r + 0.7, d)) * clamp(mix(0.22, 0.42, big) + near * 0.6 + in_, 0.0, 1.0);
    vec3 col = mix(ink.rgb, accent.rgb, in_);
    // Место, куда встанет виджет: частые точки и рамка, видны при любой плотности
    float fu = major / 8.0;
    vec2 fc = (floor((p - o) / fu) + 0.5) * fu + o;
    vec2 g = abs(p - (goal.xy + goal.zw * 0.5)) - goal.zw * 0.5 + 8.0;
    float inside = hot * (1.0 - step(-6.0, max(g.x, g.y)));
    vec2 fq = abs(p - fc);
    float fd = mix(length(fq), max(fq.x, fq.y), square);
    float fa = inside * (1.0 - smoothstep(1.3, 2.7, fd)) * 0.8;
    float edge = length(max(g, 0.0)) + min(max(g.x, g.y), 0.0);
    fa = max(fa, hot * (1.0 - smoothstep(0.6, 1.8, abs(edge))));
    col = mix(col, mix(accent.rgb, ink.rgb, bad * 0.5), step(a, fa)); a = max(a, fa) * qt_Opacity;
    fragColor = vec4(col * a, a);
}
