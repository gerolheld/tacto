#version 440
// Афиша: обложка полутоном из точек. Под курсором точки раскрываются в настоящую картинку, от удара музыки расходится волна.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float pitch;
    float square;
    float big;
    float art;        // 0..1: картинка загружена
    float aspect;     // ширина картинки к высоте
    float push;       // 0..1: курсор над афишей
    float reach;      // радиус раскрытия, px
    float pulse;      // 0..1: волна от удара, 1 значит прошла
    float edge;       // на сколько px рисунок тает к краям
    float low;        // сколько px снизу отдано подписи
    vec2 px;
    vec2 cursor;
    vec4 ink;
    float corner;     // скругление карточки
};
layout(binding = 1) uniform sampler2D cover;
// Картинка заполняет всю площадь, лишнее обрезано поровну
vec2 fit(vec2 p) { vec2 uv = p / px - 0.5; float a = px.x / px.y; if (a > aspect) uv.y *= aspect / a; else uv.x *= a / aspect; return clamp(uv + 0.5, 0.0, 1.0); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// Скруглённый край карточки: рисунок обрезает себя сам, чужая рамка с обрезкой рисовала бы по два кадра вместо одного
float card(vec2 p, vec2 s, float r) { vec2 q = abs(p - s * 0.5) - s * 0.5 + r; return clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r), 0.0, 1.0); }
void main() {
    vec2 p = qt_TexCoord0 * px, n = floor(px / pitch), o = (px - n * pitch) * 0.5, cell = clamp(floor((p - o) / pitch), vec2(0.0), n - 1.0), c = o + (cell + 0.5) * pitch;
    float open = push * (1.0 - smoothstep(reach * 0.45, reach, distance(c, cursor)));
    vec3 a = texture(cover, fit(c)).rgb, b = texture(cover, fit(p)).rgb;
    float l = dot(a, vec3(0.30, 0.59, 0.11)), hi = max(max(a.r, a.g), max(a.b, 0.02));
    // Без картинки: тихая рябь из точек
    float idle = 0.12 + 0.5 * pow(0.5 + 0.5 * sin(cell.x * 0.42 + cell.y * 0.23) * sin(cell.y * 0.37 - cell.x * 0.11), 3.0) + 0.2 * step(0.96, hash(cell));
    float v = mix(idle, 0.10 + 0.90 * pow(l, 0.60), art);
    float w = (distance(c, px * 0.5) / length(px * 0.5) - pulse * 1.25) / 0.16;
    v = clamp(v + (1.0 - pulse) * 0.35 * exp(-w * w), 0.0, 1.0);
    float fade = 1.0 - smoothstep(px.y - low - pitch * 4.0, px.y - low * 0.55, c.y) * 0.86;
    if (edge > 0.5) { vec2 e = min(c, px - c); fade *= smoothstep(0.0, edge, min(e.x, e.y)); }
    float r = pitch * 0.5 * mix(mix(0.22, big, v), 1.5, open), sq = mix(square, 1.0, open);
    vec2 q = p - c; float d = mix(length(q), max(abs(q.x), abs(q.y)), sq);
    vec3 col = mix(ink.rgb, mix(mix(ink.rgb, a / hi, 0.72), b, open), art);
    float al = (1.0 - smoothstep(r - 0.6, r + 0.6, d)) * mix(mix(0.40, 1.0, v), 1.0, open) * fade * card(p, px, corner) * qt_Opacity;
    fragColor = vec4(col * al, al);
}
